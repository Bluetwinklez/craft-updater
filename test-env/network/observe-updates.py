"""Guest-only mitmdump addon for the FilmCraft update acceptance matrix."""

import asyncio
import re
from datetime import datetime, timezone
from urllib.parse import urlsplit

from mitmproxy import ctx


RELEASE_PATH = re.compile(
    r"^/(?:repos/)?(?P<repo>(?:Bluetwinklez/filmcraft-releases(?:-test)?"
    r"|storytold/filmcraft))/releases(?:/|$)",
    re.IGNORECASE,
)
TEST_REPO = "bluetwinklez/filmcraft-releases-test"
API_HOST = "api.github.com"
WEB_HOST = "github.com"
CDN_HOST = "release-assets.githubusercontent.com"
MSI_NAME = re.compile(r"^filmcraft-\d+\.\d+\.\d+-windows-x64\.msi$")
TEST_ASSETS = set()


def load(loader):
    loader.add_option("craft_fault", str, "none", "none, delay, or corrupt")


def configure(updated):
    if "craft_fault" in updated and ctx.options.craft_fault not in {"none", "delay", "corrupt"}:
        raise ValueError("craft_fault must be none, delay, or corrupt")


def trace(message):
    # Do not include headers, arbitrary paths, response bodies, or signed CDN query strings.
    print(f"{datetime.now(timezone.utc).isoformat()} {message}", flush=True)


async def request(flow):
    host = flow.request.pretty_host.lower()
    path = flow.request.path.split("?", 1)[0]
    release = RELEASE_PATH.match(path) if host in {API_HOST, WEB_HOST} else None
    if release:
        repo = release["repo"].lower()
        asset = path.rsplit("/", 1)[-1]
        kind = asset if MSI_NAME.fullmatch(asset) else "release-check"
        trace(f"{flow.request.method} {host} {repo} {kind}")
        if repo == TEST_REPO and host == WEB_HOST and MSI_NAME.fullmatch(asset):
            flow.metadata["craft_test_msi"] = True
        if repo == TEST_REPO and host == API_HOST and ctx.options.craft_fault == "delay":
            trace("delay 30s test release API")
            await asyncio.sleep(30)
    elif host == CDN_HOST and path in TEST_ASSETS:
        trace(f"{flow.request.method} {host} test MSI transfer")
        flow.metadata["craft_test_cdn"] = True


def response(flow):
    if flow.metadata.get("craft_test_msi") and 300 <= flow.response.status_code < 400:
        target = urlsplit(flow.response.headers.get("location", ""))
        if target.hostname == CDN_HOST:
            TEST_ASSETS.add(target.path)
    if not flow.metadata.get("craft_test_cdn"):
        return
    trace(f"test MSI response status={flow.response.status_code}")
    if ctx.options.craft_fault != "corrupt" or flow.response.status_code not in {200, 206}:
        return
    content = flow.response.content
    if not content:
        return
    # Preserve the byte count while making the official digest comparison fail.
    flow.response.content = bytes([content[0] ^ 1]) + content[1:]
    trace("altered one byte of the test MSI response")
