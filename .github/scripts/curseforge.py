"""Check an existing game ZIP and send it to the WoW author API without repackaging it."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys
from typing import NamedTuple
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "packages/addon-tools"))
from addons import runtime_files


class Listing(NamedTuple):
    folder: str
    project_id: str


# Check the configured destinations before the first upload has a receipt.
LISTINGS = {
    "doteditmode": Listing("doteditmode", "1921699"),
    "dottrader": Listing("goldmaker", "1921693"),
}
FOREVER_TYPE = 88568
FOREVER_PATCHES = {"16001": "1.60.1"}
API = "https://wow.curseforge.com/api"


def archive(product):
    return Path("dist") / (LISTINGS[product].folder + ".zip")


def zip_digest(product):
    return hashlib.sha256(archive(product).read_bytes()).hexdigest()


def verified_package(product):
    folder = LISTINGS[product].folder
    root, files, _ = runtime_files(folder)
    paths = {f"{folder}/{name}": root / name for name in files}
    # ZIP timestamps vary between checkouts. Only paths and file bytes identify a release.
    digest = hashlib.sha256()
    with ZipFile(archive(product)) as package:
        if sorted(package.namelist()) != sorted(paths):
            raise ValueError("Unexpected, missing or duplicate files in the tested ZIP.")
        for name in sorted(paths):
            data = paths[name].read_bytes()
            if package.read(name) != data:
                raise ValueError(f"ZIP differs from the merged source at {name}.")
            digest.update(name.encode() + b"\0" + hashlib.sha256(data).digest())
        manifest = package.read(f"{folder}/{folder}.toc").decode("utf-8-sig").splitlines()

    if f"## Title: {product}" not in manifest:
        raise ValueError("The TOC title does not match the selected project.")
    interfaces = [line.split(":", 1)[1].strip() for line in manifest if line.startswith("## Interface:")]
    if len(interfaces) != 1 or interfaces[0] not in FOREVER_PATCHES:
        raise ValueError("Review the Forever patch for this TOC before publishing.")
    return {"runtime": digest.hexdigest(), "zip": zip_digest(product), "patch": FOREVER_PATCHES[interfaces[0]]}


def request(token, endpoint, *form):
    if not token or "\n" in token or "\r" in token:
        raise ValueError("Set the CF_API_TOKEN Actions secret to a CurseForge author token.")
    # Send the header through stdin. Never follow redirects or retry a POST.
    result = subprocess.run(
        ["curl", "--disable", "--silent", "--max-time", "90", "--header", "@-",
         "--write-out", r"\n%{http_code}", *form, API + endpoint],
        input=f"X-Api-Token: {token}\n", text=True, capture_output=True,
    )
    body, _, status = result.stdout.rpartition("\n")
    if result.returncode or status not in ("200", "201"):
        raise ValueError(f"CurseForge request failed (HTTP {status}, curl {result.returncode}).")
    return json.loads(body)


def version_id(token, patch):
    versions = request(token, "/game/wow/versions")
    if not isinstance(versions, list):
        raise ValueError("The author API did not return a list of game versions.")
    matches = [
        entry.get("id") for entry in versions
        if isinstance(entry, dict) and entry.get("gameVersionTypeID") == FOREVER_TYPE and entry.get("name") == patch
    ]
    if len(matches) != 1 or type(matches[0]) is not int or matches[0] <= 0:
        raise ValueError(f"Expected one CurseForge version for Forever {patch}.")
    return matches[0]


def upload(token, plan, version):
    product = plan["product"]
    if plan["operation"] != "beta" or plan["project"] != LISTINGS[product].project_id:
        raise ValueError("Only a Beta for the configured project can be uploaded.")
    build = plan["commit"][:12]
    metadata = {
        "displayName": f"{product} Beta {build}",
        "releaseType": "beta",
        "isMarkedForManualRelease": False,
        "gameVersions": [version],
        "changelog": f"{product} for WoW Forever {plan['patch']}. Beta build {build}.",
        "changelogType": "text",
    }
    file = f"file=@{archive(product)};filename={product}-beta-{build}.zip;type=application/zip"
    result = request(
        token, f"/projects/{plan['project']}/upload-file",
        "--form-string", "metadata=" + json.dumps(metadata),
        "--form", file,
    )
    if not isinstance(result, dict) or type(result.get("id")) is not int or result["id"] <= 0:
        raise ValueError("CurseForge did not return a file ID.")
    return result["id"]
