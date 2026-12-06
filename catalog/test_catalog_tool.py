"""Offline tests for public catalog and release evidence."""

import json
import os
from pathlib import Path
import subprocess
import sys
from unittest import TestCase, mock

import catalog_tool


class CatalogValidationTests(TestCase):
    def test_signed_channels_without_windows_profile(self):
        tool = Path(catalog_tool.__file__)
        env = {name: value for name, value in os.environ.items() if name.upper() != "USERPROFILE"}
        for channel, count in (("stable", 9), ("test", 10)):
            with self.subTest(channel=channel):
                result = subprocess.run(
                    [sys.executable, str(tool), "validate", "--channel", channel],
                    env=env,
                    capture_output=True,
                    text=True,
                    check=False,
                )
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertIn(f"({count} apps)", result.stdout)


class ReleaseEvidenceTests(TestCase):
    repo = "storytold/wordcraft"
    asset = "wordcraft-1.2.3-windows-x64.msi"
    prefix = f"https://github.com/{repo}/releases/download/v1.2.3/"
    digest = "a" * 64
    checksums = "SHA256SUMS.txt"

    def make_asset(self, name, digest=None):
        return {
            "name": name,
            "digest": digest,
            "state": "uploaded",
            "size": 100,
            "browser_download_url": self.prefix + name,
        }

    def run_validation(self, assets, sums=None):
        app = {"repo": self.repo, "id": "wordcraft"}
        release = {"tag_name": "v1.2.3", "draft": False, "prerelease": False, "assets": assets}

        def fetch(url, _limit):
            if url == f"https://api.github.com/repos/{self.repo}/releases/latest":
                return json.dumps(release).encode()
            self.assertEqual(url, self.prefix + self.checksums)
            self.assertIsNotNone(sums)
            return sums.encode()

        with mock.patch.object(catalog_tool, "fetch", side_effect=fetch), mock.patch("builtins.print"):
            catalog_tool.validate_release(app)

    def test_github_digest_only(self):
        self.run_validation([self.make_asset(self.asset, "sha256:" + self.digest)])

    def test_manifest_only_with_binary_marker_and_bom(self):
        self.run_validation(
            [self.make_asset(self.asset), self.make_asset(self.checksums)],
            f"\ufeff{self.digest.upper()} *{self.asset}\r\n",
        )

    def test_matching_sources(self):
        self.run_validation(
            [self.make_asset(self.asset, "sha256:" + self.digest), self.make_asset(self.checksums)],
            f"{self.digest}  {self.asset}\n",
        )

    def test_disagreement_fails(self):
        with self.assertRaisesRegex(ValueError, "SHA-256 do not agree"):
            self.run_validation(
                [self.make_asset(self.asset, "sha256:" + self.digest), self.make_asset(self.checksums)],
                f"{'b' * 64}  {self.asset}\n",
            )

    def test_duplicate_manifest_rows_fail(self):
        with self.assertRaisesRegex(ValueError, "exactly one SHA-256"):
            self.run_validation(
                [self.make_asset(self.asset), self.make_asset(self.checksums)],
                f"{self.digest}  {self.asset}\n" * 2,
            )

    def test_wrong_asset_link_fails(self):
        msi = self.make_asset(self.asset, "sha256:" + self.digest)
        msi["browser_download_url"] = self.prefix.replace("v1.2.3", "v1.2.4") + self.asset
        with self.assertRaisesRegex(ValueError, "unexpected download URL"):
            self.run_validation([msi])

    def test_missing_digest_fails(self):
        with self.assertRaisesRegex(ValueError, "missing digest"):
            self.run_validation([self.make_asset(self.asset)])

    def test_duplicate_assets_fail(self):
        msi = self.make_asset(self.asset, "sha256:" + self.digest)
        with self.assertRaisesRegex(ValueError, "duplicate uploaded asset"):
            self.run_validation([msi, msi])

    def test_zero_size_msi_fails(self):
        msi = self.make_asset(self.asset, "sha256:" + self.digest)
        msi["size"] = 0
        with self.assertRaisesRegex(ValueError, "invalid asset size"):
            self.run_validation([msi])
