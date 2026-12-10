"""Deterministic Lantern catalog maintenance, invoked by the PowerShell commands."""

import argparse
import base64
import hashlib
import io
import json
import os
from pathlib import Path
import re
import struct
import sys
import tomllib
import urllib.error
import urllib.request
import zlib

from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey, Ed25519PublicKey

ROOT = Path(__file__).resolve().parent
IDS = "pdfcraft wordcraft gridcraft deckcraft designcraft filmcraft photocraft vectorcraft figcraft".split()
OWNER = "Bluetwinklez"
PUBLISHER = "Learning Machines LLC"
ICON_BASE = "https://raw.githubusercontent.com/Bluetwinklez/lantern-catalog/main/catalog/icons"
MSI_SUFFIX = "-{version}-windows-x64.msi"
KEY_NAMES = {"stable": "catalog-signing.key", "test": "test-signing.key"}
LAUNCHER = {"id": "lantern", "name": "Lantern", "repo": "Bluetwinklez/lantern"}
USER_AGENT = "lantern/1.0.0"
ID = re.compile(r"[a-z][a-z0-9-]{0,79}\Z")
REPO = re.compile(r"[A-Za-z0-9][A-Za-z0-9_.-]{0,99}\Z")
GUID = re.compile(r"[0-9A-F]{8}(?:-[0-9A-F]{4}){3}-[0-9A-F]{12}\Z")
SHA = re.compile(r"[0-9a-f]{64}\Z")
STABLE_VERSION = re.compile(r"v?(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\Z")

VISUAL_FIELDS = ("id", "name", "tagline", "color", "ink_light", "ink_dark")
OFFICIAL_FIELDS = ("former_ids", "former_names", "former_bundles", "mac_team", "mac_bundle_name",
                   "desktop_categories", "startup_wm_class")
# Lantern and the checked-in Windows install policies of the nine official apps.
RESERVED_UPGRADES = {
    "799B7328-2EAB-4C1A-8D51-674CF7FB0753",
    "EA00C367-7270-4C50-9D8B-A7A5C88AD27F",
    "075497F9-E861-45D0-9C7F-A74F8C34E6BA",
    "5511327B-F305-41BE-92D0-EB84944E7C4D",
    "6F9C69E7-7825-40D2-BF26-C274DA676425",
    "49E87D30-BB68-4896-AA1D-F45C833CFC3C",
    "31E6FB14-9DBC-41DD-B24B-26B71FB31B62",
    "D9660F32-2D0A-4ABE-B73D-17BE25F1542C",
    "601C6437-08AE-4645-ADCC-27F036C2EA2F",
    "7F8B9827-D065-41B7-A514-2A454B21F484",
    "00000000-0000-0000-0000-000000000000",
}
COMMON_FIELDS = set(VISUAL_FIELDS) | {"kind", "repo", "publisher", "msi_publisher", "icon_url", "icon_sha256", "details"}
COMMUNITY_FIELDS = {"authenticode_subject", "upgrade_code", "msi_asset", "checksums"}


def sha(data):
    return hashlib.sha256(data).hexdigest()


def require(condition, message):
    if not condition:
        raise ValueError(message)


def text(value):
    return isinstance(value, str) and 0 < len(value) <= 1024 and not any(ord(c) < 32 or ord(c) == 127 for c in value)


def details_text(value):
    return isinstance(value, str) and 0 < len(value) <= 8192 and all(c in '\n\t' or 32 <= ord(c) != 127 for c in value)


def key_file(channel, key_dir):
    return key_dir / KEY_NAMES[channel]


def private_key(path):
    key = serialization.load_pem_private_key(path.read_bytes(), password=None)
    require(isinstance(key, Ed25519PrivateKey), "signing key is not Ed25519")
    return key


def export_keys(args):
    for channel in KEY_NAMES:
        path = key_file(channel, args.key_dir)
        if not path.exists():
            key = Ed25519PrivateKey.generate()
            data = key.private_bytes(serialization.Encoding.PEM, serialization.PrivateFormat.PKCS8,
                                     serialization.NoEncryption())
            with path.open("xb") as handle:
                handle.write(data)
        key = private_key(path)
        pem = key.public_key().public_bytes(serialization.Encoding.PEM, serialization.PublicFormat.SubjectPublicKeyInfo)
        suffix = "-test" if channel == "test" else ""
        files = (args.launcher / "crates/core/assets" / f"launcher-catalog{suffix}-public-key.pem",
                 ROOT / f"{channel}-public-key.pem")
        for out in files:
            if not out.is_file() or out.read_bytes().replace(b"\r\n", b"\n") != pem:
                out.write_bytes(pem)


def encoded(value):
    return json.dumps(value, ensure_ascii=False, separators=(", ", ": "))


def table(lines, fields):
    lines.extend(f"{key} = {encoded(value)}" for key, value in fields.items())


def png_chunk(kind, data):
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))


def original_icon(app_id):
    """Original geometric marks with an app-specific color and dot pattern."""
    digest = hashlib.sha256(app_id.encode()).digest()
    bg = tuple(39 + (c % 74) for c in digest[:3])
    fg = tuple(168 + (c % 72) for c in digest[3:6])
    rows = io.BytesIO()
    for y in range(96):
        rows.write(b"\0")
        for x in range(96):
            inner = 13 <= x < 83 and 13 <= y < 83
            dot = 27 <= x < 69 and 27 <= y < 69 and bool(digest[(x-27)//14 + 3*((y-27)//14)+6] & 1)
            frame = inner and (x in range(13, 17) or x in range(79, 83) or y in range(13, 17) or y in range(79, 83))
            rows.write(bytes(fg if frame or dot else bg))
    header = struct.pack(">IIBBBBB", 96, 96, 8, 2, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + png_chunk(b"IHDR", header) + png_chunk(b"IDAT", zlib.compress(rows.getvalue(), 9)) + png_chunk(b"IEND", b"")


def icon_fields(record):
    app_id = record["id"]
    require(bool(ID.fullmatch(app_id)), f"invalid id {app_id}")
    data = original_icon(app_id)
    digest = sha(data)
    name = f"{app_id}-{digest}.png"
    (ROOT / "icons").mkdir(exist_ok=True)
    (ROOT / "icons" / name).write_bytes(data)
    record.update(icon_url=f"{ICON_BASE}/{name}", icon_sha256=digest)


def verify_bytes(raw, signature, pem):
    require(0 < len(raw) <= 1 << 20 and 0 < len(signature) <= 128, "signed input exceeds size limits")
    key = serialization.load_pem_public_key(pem)
    require(isinstance(key, Ed25519PublicKey), "public key is not Ed25519")
    key.verify(base64.b64decode(signature.strip(), validate=True), raw)


def validate_document(doc, channel):
    require(set(doc) == {"catalog_sequence", "launcher", "apps"}, "unexpected top-level fields")
    seq = doc["catalog_sequence"]
    require(type(seq) is int and 0 < seq < 1 << 63, "catalog_sequence must be a positive signed 64-bit integer")
    require(doc["launcher"] == LAUNCHER, "launcher identity is not Lantern")
    apps = doc["apps"]
    require(isinstance(apps, list) and 0 < len(apps) <= 64, "invalid app count")
    ids, aliases, repos, upgrades, hashes, official = set(), set(), set(), set(), set(), set()
    for app in apps:
        app_id = app["id"]
        kind = app["kind"]
        require(kind in {"official", "community"}, f"{app_id}: invalid kind")
        require(bool(ID.fullmatch(app_id)) and app_id not in ids and app_id not in {"lantern", "craft-hub", "artcraft-launcher"},
                f"{app_id}: invalid or duplicate id")
        ids.add(app_id)
        for key in ("name", "tagline", "publisher", "msi_publisher"):
            require(text(app[key]), f"{app_id}: invalid {key}")
        require(not app["name"].endswith((" ", ".")) and not set(app["name"]) & set('/\\:*?"<>|'), f"{app_id}: unsafe product name")
        for key in ("color", "ink_light", "ink_dark"):
            require(isinstance(app[key], list) and len(app[key]) == 3 and
                    all(type(c) is int and 0 <= c <= 255 for c in app[key]), f"{app_id}: invalid {key}")
        repo = app["repo"]
        require(repo.lower() not in repos, f"{app_id}: duplicate repository")
        repos.add(repo.lower())
        if kind == "official":
            require(set(app) <= COMMON_FIELDS | set(OFFICIAL_FIELDS), f"{app_id}: unexpected official field")
            require(app_id in IDS and repo == f"storytold/{app_id}" and
                    app["publisher"] == app["msi_publisher"] == PUBLISHER, f"{app_id}: invalid official identity")
            official.add(app_id)
            for alias in app.get("former_ids", []):
                require(bool(ID.fullmatch(alias)) and alias not in aliases, f"{app_id}: duplicate or invalid former id")
                aliases.add(alias)
        else:
            require(set(app) <= COMMON_FIELDS | COMMUNITY_FIELDS, f"{app_id}: unexpected community field")
            parts = repo.split("/")
            require(len(parts) == 2 and parts[0] == OWNER and bool(REPO.fullmatch(parts[1])), f"{app_id}: unapproved repository")
            upgrade = app["upgrade_code"]
            require(bool(GUID.fullmatch(upgrade)) and upgrade not in upgrades and
                    upgrade not in RESERVED_UPGRADES,
                    f"{app_id}: invalid or duplicate upgrade code")
            upgrades.add(upgrade)
            require(text(app.get("authenticode_subject", "-")) and app["msi_asset"] == app_id + MSI_SUFFIX and
                    app["checksums"] == "SHA256SUMS.txt", f"{app_id}: invalid MSI policy")
        digest = app["icon_sha256"]
        name = f"{app_id}-{digest}.png"
        require(bool(SHA.fullmatch(digest)) and digest not in hashes and app["icon_url"] == f"{ICON_BASE}/{name}",
                f"{app_id}: invalid or duplicate icon identity")
        hashes.add(digest)
        icon = (ROOT / "icons" / name).read_bytes()
        require(len(icon) <= 256 << 10 and icon[:8] == b"\x89PNG\r\n\x1a\n" and icon[12:16] == b"IHDR"
                and all(0 < n <= 512 for n in struct.unpack(">II", icon[16:24])) and sha(icon) == digest,
                f"{app_id}: icon content does not match")
        if "details" in app:
            details = app["details"]
            require(set(details) <= {"headline", "about", "platforms", "features"} and
                    all(details_text(details.get(k)) for k in ("headline", "about", "platforms")) and
                    len(details.get("features", [])) <= 16, f"{app_id}: invalid details")
            for feature in details.get("features", []):
                require(set(feature) == {"title", "text"} and all(details_text(v) for v in feature.values()), f"{app_id}: invalid feature")
    require(official == set(IDS), "all nine official applications are required")
    require(not ids & aliases, "a former id collides with a current id")
    return apps


def generate(args):
    raw = args.source.read_bytes()
    verify_bytes(raw, args.source_signature.read_bytes(), args.source_key.read_bytes())
    upstream = tomllib.loads(raw.decode())
    official = {app["id"]: app for app in upstream["apps"] if app["id"] in IDS and app["kind"] == "official"}
    require(len(official) == len(IDS), "upstream catalog does not contain the complete official suite")
    target = catalog_path(args.channel)
    previous = tomllib.loads(target.read_text("utf-8")) if target.exists() else {}
    sequence = previous.get("catalog_sequence", 0) + 1
    records = []
    for app_id in IDS:
        src = official[app_id]
        require(src["repo"] == f"storytold/{app_id}" and src["windows_msi_publisher"] == PUBLISHER,
                f"{app_id}: unexpected upstream Windows identity")
        record = {key: src[key] for key in (*VISUAL_FIELDS, *OFFICIAL_FIELDS) if key in src}
        record.update(kind="official", repo=src["repo"], publisher=PUBLISHER, msi_publisher=PUBLISHER)
        if "details" in src:
            record["details"] = {key: src["details"][key] for key in ("headline", "about", "platforms", "features") if key in src["details"]}
        records.append(record)
    extra = tomllib.loads(args.extra.read_text("utf-8"))["apps"] if args.extra else []
    require(all(row.get("kind") == "community" for row in extra), "--extra accepts community rows only")
    records.extend(sorted(extra, key=lambda row: row["id"]))
    for record in records:
        icon_fields(record)
    lines = [f"catalog_sequence = {sequence}", "", "[launcher]", *(f"{k} = {encoded(v)}" for k, v in LAUNCHER.items())]
    for record in records:
        lines.extend(["", "[[apps]]"])
        table(lines, {k: v for k, v in record.items() if k != "details"})
        if details := record.get("details"):
            lines.extend(["", "[apps.details]"])
            table(lines, {k: v for k, v in details.items() if k != "features"})
            for feature in details.get("features", []):
                lines.extend(["", "[[apps.details.features]]"])
                table(lines, feature)
    output = ("\n".join(lines) + "\n").encode()
    validate_document(tomllib.loads(output.decode()), args.channel)
    target.parent.mkdir(exist_ok=True)
    target.write_bytes(output)
    print(f"{args.channel} sequence {sequence}, {len(records)} apps")


def catalog_path(channel):
    return ROOT / channel / "launcher-catalog.toml"


def apps_catalog_path(channel):
    """What current Lantern reads: the same catalog without the suite rows."""
    return ROOT / channel / "apps-catalog.toml"


def derive_apps_catalog(raw):
    header, *blocks = raw.decode().split("\n[[apps]]\n")
    kept = [block for block in blocks if '\nkind = "official"\n' not in f"\n{block}\n"]
    text_out = header + "".join(f"\n[[apps]]\n{block}" for block in kept)
    return (text_out.rstrip("\n") + "\n").encode()


def write_signed(target, raw, args):
    signature = private_key(key_file(args.channel, args.key_dir)).sign(raw)
    verify_bytes(raw, base64.b64encode(signature), (ROOT / f"{args.channel}-public-key.pem").read_bytes())
    target.write_bytes(raw)
    target.with_suffix(".toml.sig").write_bytes(base64.b64encode(signature) + b"\n")


def sign(args):
    target = catalog_path(args.channel)
    raw = target.read_bytes()
    validate_document(tomllib.loads(raw.decode()), args.channel)
    write_signed(target, raw, args)
    write_signed(apps_catalog_path(args.channel), derive_apps_catalog(raw), args)
    print(f"Signed {args.channel} catalogs")


def announcements_path(channel):
    return ROOT / channel / "launcher-announcements.toml"


def sign_announcements(args):
    target = announcements_path(args.channel)
    raw = target.read_bytes()
    document = tomllib.loads(raw.decode())
    require(set(document) <= {"announcements", "alerts"}, "announcements file has keys other than announcements and alerts")
    for kind in ("announcements", "alerts"):
        rows = document.get(kind, [])
        require(isinstance(rows, list) and len(rows) <= 20, f"{kind} must be a list of at most 20 rows")
        for row in rows:
            require(isinstance(row, dict) and text(row.get("id")), f"every row of {kind} needs an id")
            require(text(row.get("title", "x")) and details_text(row.get("body", "x")), f"{row.get('id')}: bad title or body")
            require(str(row.get("link", "https://")).startswith("https://"), f"{row.get('id')}: links must be https")
    signature = private_key(key_file(args.channel, args.key_dir)).sign(raw)
    verify_bytes(raw, base64.b64encode(signature), (ROOT / f"{args.channel}-public-key.pem").read_bytes())
    target.with_suffix(".toml.sig").write_bytes(base64.b64encode(signature) + b"\n")
    print(f"Signed {args.channel} announcements")


def fetch(url, max_bytes):
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=30) as response:
        data = response.read(max_bytes + 1)
    require(len(data) <= max_bytes, f"response too large: {url}")
    return data


def validate_release(app):
    repo, app_id = app["repo"], app["id"]
    release = json.loads(fetch(f"https://api.github.com/repos/{repo}/releases/latest", 2 << 20))
    tag = release["tag_name"]
    match = STABLE_VERSION.fullmatch(tag)
    require(match and not release["draft"] and not release["prerelease"], f"{repo}: no canonical stable release")
    version = ".".join(match.groups())
    wanted = app.get("msi_asset", app_id + MSI_SUFFIX).replace("{version}", version)
    assets = {asset["name"]: asset for asset in release["assets"] if asset["state"] == "uploaded"}
    require(wanted in assets, f"{repo}: missing {wanted}")
    digest = assets[wanted].get("digest") or ""
    if not digest.startswith("sha256:") or not SHA.fullmatch(digest[7:]):
        name = app.get("checksums", "SHA256SUMS.txt")
        require(name in assets, f"{repo}: missing digest and {name}")
        url = f"https://github.com/{repo}/releases/download/{tag}/{name}"
        lines = fetch(url, 1 << 20).decode().splitlines()
        require(any(re.fullmatch(r"[0-9a-fA-F]{64}\s+\*?" + re.escape(wanted), line) for line in lines),
                f"{repo}: checksum manifest doesn't cover {wanted}")
    print(f"{repo}: {wanted} and SHA-256 metadata")


def validate(args):
    target = catalog_path(args.channel)
    raw = target.read_bytes()
    verify_bytes(raw, target.with_suffix(".toml.sig").read_bytes(), (ROOT / f"{args.channel}-public-key.pem").read_bytes())
    doc = tomllib.loads(raw.decode())
    apps = validate_document(doc, args.channel)
    derived = apps_catalog_path(args.channel)
    derived_raw = derived.read_bytes()
    verify_bytes(derived_raw, derived.with_suffix(".toml.sig").read_bytes(), (ROOT / f"{args.channel}-public-key.pem").read_bytes())
    require(derived_raw == derive_apps_catalog(raw), "apps-catalog.toml is out of date: run sign")
    failures = []
    if args.online:
        for app in apps:
            try:
                validate_release(app)
            except (OSError, ValueError, KeyError) as exc:
                failures.append(f"{app['id']}: {exc}")
    require(not failures, "\n".join(failures))
    community = sum(app["kind"] == "community" for app in apps)
    print(f"Verified {args.channel} sequence {doc['catalog_sequence']} ({len(apps)} apps; {community} in apps-catalog.toml)")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(required=True)
    keys = commands.add_parser("keys")
    keys.add_argument("--launcher", required=True, type=Path)
    keys.add_argument("--key-dir", required=True, type=Path)
    keys.set_defaults(run=export_keys)
    for name, operation in (("generate", generate), ("sign", sign), ("sign-announcements", sign_announcements), ("validate", validate)):
        command = commands.add_parser(name)
        command.add_argument("--channel", choices=KEY_NAMES, default="stable")
        command.set_defaults(run=operation)
        if name == "generate":
            for param in ("source", "source-signature", "source-key"):
                command.add_argument(f"--{param}", required=True, type=Path)
            command.add_argument("--extra", type=Path)
        if name in ("sign", "sign-announcements"):
            command.add_argument("--key-dir", type=Path, default=Path(os.environ["USERPROFILE"]) / ".lantern")
        if name == "validate":
            command.add_argument("--online", action="store_true")
    args = parser.parse_args()
    try:
        args.run(args)
    except Exception as exc:
        print(f"Catalog operation failed: {type(exc).__name__}: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
