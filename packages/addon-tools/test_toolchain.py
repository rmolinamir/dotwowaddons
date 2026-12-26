"""Check all supported mise targets, including platforms this runner cannot execute."""
from pathlib import Path
import json
import tomllib

root = Path(__file__).resolve().parents[2]
config = tomllib.loads((root / "mise.toml").read_text())
lock = tomllib.loads((root / "mise.lock").read_text())

manager = json.loads((root / "package.json").read_text())["packageManager"]
assert manager == "pnpm@" + config["tools"]["pnpm"], "Align packageManager and mise.toml"

for name, request in config["tools"].items():
    version = request if isinstance(request, str) else request["version"]
    tool, = lock["tools"][name]
    assert version == tool["version"], f"{name} needs a lockfile update"
    for platform in ("linux-x64", "linux-arm64", "macos-x64", "macos-arm64"):
        target = tool[f"platforms.{platform}"]
        assert target["url"] and target["checksum"], (name, platform)
        for dependency in target.get("conda_deps", []):
            package = lock["conda-packages"][platform][dependency]
            assert package["url"] and package["checksum"], (name, platform, dependency)

print("PASS: mise tool versions and platform dependencies")
