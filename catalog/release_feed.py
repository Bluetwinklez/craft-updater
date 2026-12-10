"""Builds and signs Lantern's release feed: every catalog app's latest releases in one signed file.

Lantern reads `releases.toml` from the `feed` branch before asking GitHub, so a check costs one
request to raw.githubusercontent.com instead of one GitHub API request per app (GitHub allows 60
unauthenticated requests an hour). The feed has its own Ed25519 key: the private half lives only in
this repository's `RELEASE_FEED_SIGNING_KEY` secret, the public half is pinned in Lantern. The
catalog key never leaves the maintainer's machine.

The feed only vouches for release metadata. Lantern still accepts downloads only from each app's
pinned repository and checks them against the release's checksums and the MSI's identity.
"""

import argparse
import base64
import datetime
import json
import os
from pathlib import Path
import re
import sys
import tomllib
import urllib.request

from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey, Ed25519PublicKey

ROOT = Path(__file__).resolve().parent
CHANNELS = ("stable", "test")
PUBLIC_KEY = ROOT / "release-feed-public-key.pem"
USER_AGENT = "lantern-release-feed/1.0"
# Lantern refuses a feed above 1 MiB; notes are cut well below that.
MAX_BYTES = 1 << 20
MAX_NOTES = 8 * 1024
MAX_ASSETS = 60
REPO = re.compile(r"[A-Za-z0-9][A-Za-z0-9_.-]{0,99}/[A-Za-z0-9][A-Za-z0-9_.-]{0,99}\Z")
TAG = re.compile(r"[A-Za-z0-9][A-Za-z0-9._+-]{0,63}\Z")
SHA = re.compile(r"sha256:([0-9a-f]{64})\Z")


def fail(message):
    print(f"error: {message}", file=sys.stderr)
    sys.exit(1)


def targets():
    """The launcher and every app of every channel's catalog: (key, id, repo)."""
    seen = {}
    for channel in CHANNELS:
        path = ROOT / channel / "launcher-catalog.toml"
        if not path.is_file():
            continue
        doc = tomllib.loads(path.read_text(encoding="utf-8"))
        rows = [("launcher", doc["launcher"]["id"], doc["launcher"]["repo"])]
        rows += [("apps", app["id"], app["repo"]) for app in doc.get("apps", [])]
        for kind, app_id, repo in rows:
            if not REPO.match(repo):
                fail(f"{app_id}: bad repository {repo!r}")
            key = (kind, app_id)
            if key in seen and seen[key].lower() != repo.lower():
                fail(f"{app_id} names two repositories: {seen[key]} and {repo}")
            seen.setdefault(key, repo)
    return [(kind, app_id, repo) for (kind, app_id), repo in seen.items()]


def github(path, token):
    request = urllib.request.Request(f"https://api.github.com{path}", headers={
        "Accept": "application/vnd.github+json",
        "User-Agent": USER_AGENT,
        "X-GitHub-Api-Version": "2022-11-28",
        **({"Authorization": f"Bearer {token}"} if token else {}),
    })
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)


def is_nightly(tag):
    pre = tag.lstrip("v").split("+")[0].partition("-")[2]
    return any(part.lower() == "nightly" for part in pre.split("."))


def channels(releases):
    """The newest stable, prerelease (beta/RC) and nightly, as GitHub lists them (newest first)."""
    picked = {}
    for release in releases:
        if release.get("draft") or not TAG.match(release.get("tag_name") or ""):
            continue
        tag = release["tag_name"]
        name = "nightly" if release.get("prerelease") and is_nightly(tag) else "prerelease" if release.get("prerelease") else "stable"
        picked.setdefault(name, release)
    return picked


def entry(release, repo):
    tag = release["tag_name"]
    assets = []
    for asset in release.get("assets", [])[:MAX_ASSETS]:
        name = asset.get("name") or ""
        if not TAG.match(name):
            continue
        digest = SHA.match(asset.get("digest") or "")
        assets.append({
            "name": name,
            "size_bytes": int(asset.get("size") or 0),
            # Lantern accepts only this exact link under the app's pinned repository.
            "download_url": f"https://github.com/{repo}/releases/download/{tag}/{name}",
            **({"sha256": digest.group(1)} if digest else {}),
        })
    notes = release.get("body") or ""
    if len(notes) > MAX_NOTES:
        notes = notes[:MAX_NOTES].rstrip() + "\n\n…"
    return {
        "tag": tag,
        "name": release.get("name") or tag,
        "published_at": release.get("published_at") or "",
        "html_url": f"https://github.com/{repo}/releases/tag/{tag}",
        "prerelease": bool(release.get("prerelease")),
        "notes_markdown": notes,
        "assets": assets,
    }


def string(value):
    """A TOML basic string: JSON escapes for quotes, backslashes and control characters only."""
    out = []
    for char in value:
        if char in '"\\':
            out.append("\\" + char)
        elif ord(char) < 0x20 or ord(char) == 0x7F:
            out.append({"\n": "\\n", "\t": "\\t", "\r": "\\r"}.get(char, f"\\u{ord(char):04x}"))
        else:
            out.append(char)
    return '"' + "".join(out) + '"'


def value(item):
    if isinstance(item, bool):
        return "true" if item else "false"
    if isinstance(item, int):
        return str(item)
    return string(item)


def render(generated_at, rows):
    lines = [f"generated_at = {string(generated_at)}"]
    for kind, app_id, repo, picked in rows:
        header = "launcher" if kind == "launcher" else "apps"
        lines += ["", "[launcher]" if kind == "launcher" else "[[apps]]", f"id = {string(app_id)}", f"repo = {string(repo)}"]
        lines.append(f"[{header}.releases]")
        for channel in ("stable", "prerelease", "nightly"):
            if channel not in picked:
                continue
            release = picked[channel]
            lines.append(f"[{header}.releases.{channel}]")
            lines += [f"{key} = {value(release[key])}" for key in ("tag", "name", "published_at", "html_url", "prerelease", "notes_markdown")]
            for asset in release["assets"]:
                lines.append(f"[[{header}.releases.{channel}.assets]]")
                lines += [f"{key} = {value(val)}" for key, val in asset.items()]
    return ("\n".join(lines) + "\n").encode("utf-8")


def build(args):
    token = os.environ.get("GITHUB_TOKEN", "")
    rows = []
    # The launcher table must come before the [[apps]] array in TOML.
    for kind, app_id, repo in sorted(targets(), key=lambda t: (t[0] != "launcher", t[1])):
        # Any failure stops the run: the last published feed stays, and ages out of Lantern's trust.
        releases = github(f"/repos/{repo}/releases?per_page=50", token)
        picked = {name: entry(release, repo) for name, release in channels(releases).items()}
        rows.append((kind, app_id, repo, picked))
    now = datetime.datetime.now(datetime.timezone.utc).replace(microsecond=0).strftime("%Y-%m-%dT%H:%M:%SZ")
    data = render(now, rows)
    check(data)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_bytes(data)
    print(f"Wrote {len(rows)} entries to {args.out} ({len(data)} bytes)")


def check(data):
    if len(data) > MAX_BYTES:
        fail(f"feed is {len(data)} bytes, above {MAX_BYTES}")
    doc = tomllib.loads(data.decode("utf-8"))
    if "generated_at" not in doc:
        fail("feed has no generated_at")


def body(data):
    """The feed without its timestamp, to tell a real change from a refresh."""
    return data.split(b"\n", 1)[1] if b"\n" in data else b""


def changed(args):
    """Prints `publish` when the new feed differs from the published one or that one is getting old."""
    new = args.new.read_bytes()
    old = args.old.read_bytes() if args.old.is_file() else b""
    stale = True
    if old:
        try:
            stamp = tomllib.loads(old.decode("utf-8"))["generated_at"]
            when = datetime.datetime.fromisoformat(str(stamp).replace("Z", "+00:00"))
            stale = datetime.datetime.now(datetime.timezone.utc) - when > datetime.timedelta(hours=args.refresh_hours)
        except (ValueError, KeyError, tomllib.TOMLDecodeError):
            stale = True
    print("publish" if stale or body(old) != body(new) else "keep")


def sign(args):
    data = args.file.read_bytes()
    check(data)
    pem = os.environ.get("RELEASE_FEED_SIGNING_KEY", "").encode()
    if not pem and args.key:
        pem = args.key.read_bytes()
    if not pem:
        fail("RELEASE_FEED_SIGNING_KEY is not set")
    key = serialization.load_pem_private_key(pem, password=None)
    if not isinstance(key, Ed25519PrivateKey):
        fail("the release feed key is not Ed25519")
    signature = base64.b64encode(key.sign(data))
    public = serialization.load_pem_public_key(PUBLIC_KEY.read_bytes())
    if not isinstance(public, Ed25519PublicKey):
        fail("the pinned release feed key is not Ed25519")
    public.verify(base64.b64decode(signature), data)
    args.file.with_name(args.file.name + ".sig").write_bytes(signature + b"\n")
    print(f"Signed {args.file}")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    commands = parser.add_subparsers(dest="command", required=True)
    p = commands.add_parser("build")
    p.add_argument("--out", type=Path, required=True)
    p.set_defaults(run=build)
    p = commands.add_parser("changed")
    p.add_argument("--new", type=Path, required=True)
    p.add_argument("--old", type=Path, required=True)
    p.add_argument("--refresh-hours", type=float, default=6)
    p.set_defaults(run=changed)
    p = commands.add_parser("sign")
    p.add_argument("file", type=Path)
    p.add_argument("--key", type=Path, help="PEM file, when RELEASE_FEED_SIGNING_KEY is not set")
    p.set_defaults(run=sign)
    args = parser.parse_args()
    args.run(args)


if __name__ == "__main__":
    main()
