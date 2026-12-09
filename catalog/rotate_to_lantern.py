"""One-off: move both channels to the Lantern identity under new signing keys, and add Spotifast.

Keys are created in %USERPROFILE%\\.lantern if missing (never overwritten). Each catalog keeps its
apps, gets the Lantern launcher identity, icon URLs under lantern-catalog and the next sequence
number, and is signed with its channel's new key. The public keys are written here and into the
launcher checkout given with --launcher.
"""

import argparse
import os
import tomllib
from pathlib import Path
from types import SimpleNamespace

import catalog_tool as ct

SPOTIFAST = {
    "id": "spotifast",
    "name": "Spotifast",
    "tagline": "A fast, native player for Spotify",
    "kind": "community",
    "repo": "Bluetwinklez/spotifast",
    "publisher": "Carmine Paolino",
    "msi_publisher": "Carmine Paolino",
    "authenticode_subject": "CN=PlentyLabs UG (haftungsbeschränkt) & Co. KG, O=PlentyLabs UG (haftungsbeschränkt) & Co. KG, L=Berlin, S=Berlin, C=DE",
    "upgrade_code": "3DFFED43-88FE-4A31-9461-50BE03094316",
    "msi_asset": "spotifast-{version}-windows-x64.msi",
    "checksums": "SHA256SUMS.txt",
    "color": [30, 215, 96],
    "ink_light": [17, 128, 58],
    "ink_dark": [92, 230, 140],
    "details": {
        "headline": "Spotify, without the browser engine.",
        "about": "A native Spotify player: low memory, instant start, media keys and themes. "
                 "You sign in with your Spotify account when it first starts; playback needs Spotify Premium.",
        "platforms": "Windows, macOS, Linux",
    },
}


def render(sequence, records):
    lines = [f"catalog_sequence = {sequence}", "", "[launcher]", *(f"{k} = {ct.encoded(v)}" for k, v in ct.LAUNCHER.items())]
    for record in records:
        lines.extend(["", "[[apps]]"])
        ct.table(lines, {k: v for k, v in record.items() if k != "details"})
        if details := record.get("details"):
            lines.extend(["", "[apps.details]"])
            ct.table(lines, {k: v for k, v in details.items() if k != "features"})
            for feature in details.get("features", []):
                lines.extend(["", "[[apps.details.features]]"])
                ct.table(lines, feature)
    return ("\n".join(lines) + "\n").encode()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--launcher", required=True, type=Path)
    parser.add_argument("--key-dir", type=Path, default=Path(os.environ["USERPROFILE"]) / ".lantern")
    args = parser.parse_args()
    args.key_dir.mkdir(exist_ok=True)
    ct.export_keys(SimpleNamespace(launcher=args.launcher, key_dir=args.key_dir))
    for channel in ct.KEY_NAMES:
        target = ct.catalog_path(channel)
        doc = tomllib.loads(target.read_text("utf-8"))
        records = [dict(app) for app in doc["apps"] if app["id"] != SPOTIFAST["id"]]
        if channel == "stable":
            records.append(dict(SPOTIFAST, details=dict(SPOTIFAST["details"])))
        for record in records:
            # Keep each existing icon (the same PNG bytes, so the same digest); only its URL moves
            # to lantern-catalog. A new app gets an original mark from the catalog tool.
            if digest := record.get("icon_sha256"):
                record["icon_url"] = f"{ct.ICON_BASE}/{record['id']}-{digest}.png"
            else:
                ct.icon_fields(record)
        output = render(doc["catalog_sequence"] + 1, records)
        ct.validate_document(tomllib.loads(output.decode()), channel)
        target.write_bytes(output)
        ct.sign(SimpleNamespace(channel=channel, key_dir=args.key_dir))


if __name__ == "__main__":
    main()
