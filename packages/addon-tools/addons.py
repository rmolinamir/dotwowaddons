"""Scaffold, test and package independent WoW add-ons."""
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[2]


def validate_name(name):
    if not re.fullmatch(r"[a-z][a-z0-9_]*", name):
        raise ValueError(f"Invalid add-on name {name!r}. Use lowercase letters, digits and underscores.")


def create(name):
    validate_name(name)
    package = ROOT / "src" / name
    runtime = package / "src"
    docs = ROOT / "docs" / name
    for path in (package, docs):
        if path.exists() or path.is_symlink():
            raise ValueError(f"Already exists: {path}")
    for path in (runtime, docs):
        path.mkdir(parents=True)
    manifest = {
        "name": f"@dotwowaddons/{name}",
        "private": True,
        "type": "module",
        "scripts": {
            "build": f"make -C ../.. build ADDON={name}",
            "test": f"make -C ../.. test ADDON={name}",
        },
        "devDependencies": {"@dotwowaddons/test-kit": "workspace:*"},
    }
    (package / "package.json").write_text(json.dumps(manifest, indent=2) + "\n")
    (runtime / f"{name}.toc").write_text(f"""## Interface: 16001
## Title: {name}

Main.lua
""")
    (runtime / ".wowluarc.json").write_text("""{
  "addonRoot": true,
  "ignore": ["*.test.lua", "**/*.test.lua"],
  "flavors": ["forever"],
  "diagnostics": { "enable": ["need-check-nil", "nil-index", "invalid-op"] }
}
""")
    (runtime / "Main.lua").write_text("local name, addon = ...\naddon.name = name\n")
    (runtime / "Main.test.lua").write_text(f'''it("loads in manifest order", function()
    local loadAddon = dofile("packages/test-kit/src/manifest.lua")
    local addon = loadAddon("{name}", loadfile)
    expect(addon.name).toBe("{name}")
end)
''')
    (docs / "README.md").write_text(f"# {name}\n\nTarget: WoW Forever.\n\nDescribe the player goal, owned data and in-game checks here.\n")


def runtime_files(name):
    validate_name(name)
    package = ROOT / "src" / name
    if package.is_symlink() or (package / "package.json").is_symlink():
        raise ValueError(f"Expected a local workspace at {package}")
    metadata = json.loads((package / "package.json").read_text())
    if metadata.get("name") != f"@dotwowaddons/{name}" or metadata.get("private") is not True:
        raise ValueError(f"Invalid private add-on package: {name}")
    root = package / "src"
    toc = root / f"{name}.toc"
    if root.is_symlink() or toc.is_symlink() or not toc.is_file():
        raise ValueError(f"Expected a local manifest at {toc}")
    files = []
    suites = []
    for path in sorted(root.rglob("*")):
        if path.is_symlink():
            raise ValueError(f"Linked path in runtime: {path}")
        if path.is_file() and path != root / ".wowluarc.json":
            relative = path.relative_to(root).as_posix()
            if relative.endswith(".test.lua"):
                suites.append(relative)
            else:
                files.append(relative)
    entries = set()
    for raw in toc.read_text(encoding="utf-8-sig").splitlines():
        entry = raw.strip().replace(chr(92), "/")
        if not entry or entry.startswith("#"):
            continue
        if entry not in files or entry in entries:
            raise ValueError(f"{name}: missing, external or duplicate entry {entry}")
        entries.add(entry)
    if not entries:
        raise ValueError(f"{name}: empty manifest")
    for file in files:
        if file == toc.name or file in entries:
            continue
        if Path(file).suffix.lower() not in {".blp", ".tga", ".ogg", ".mp3", ".ttf"}:
            raise ValueError(f"{name}: unexpected runtime file {file}")
    return root, files, suites


def select_suites(suites, selected):
    def matches(file):
        module = file.removesuffix(".test.lua").removesuffix(".wow").lower()
        return selected in (module, Path(module).name, Path(module).name.split(".")[0])

    matches_filter = [file for file in suites if not selected or matches(file)]
    if not matches_filter:
        raise ValueError(f"No test files found for {selected or 'this add-on'}")
    return matches_filter


def workspace_names():
    for folder in (ROOT / "src").iterdir():
        if not folder.is_dir():
            continue
        if folder.is_symlink():
            raise ValueError(f"Expected a local workspace at {folder}")
        # Git leaves these ignored directories behind when a package moves.
        if any(child.name not in {"node_modules", "test-results"} for child in folder.iterdir()):
            yield folder.name


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["new", "clean", "check", "syntax", "lint", "format", "format-check", "test", "package"])
    parser.add_argument("name", nargs="?")
    args = parser.parse_args()
    if args.action == "new":
        if not args.name:
            parser.error("new needs an add-on name")
        return create(args.name)
    names = [args.name] if args.name else sorted(workspace_names())
    if not names:
        parser.error("no add-ons found")
    for name in names:
        if args.action == "clean":
            validate_name(name)
            (ROOT / "dist" / f"{name}.zip").unlink(missing_ok=True)
            continue
        root, files, suites = runtime_files(name)
        if args.action in ("syntax", "format", "format-check"):
            paths = [root / file for file in files + suites if file.endswith(".lua")]
            paths.extend(sorted((root.parent / "tests").rglob("*.lua")))
            if name == names[0]:
                paths.extend(sorted((ROOT / "packages/test-kit/src").rglob("*.lua")))
            if args.action == "syntax":
                luac = os.environ.get("LUAC") or shutil.which("luac5.1") or "luac"
                for path in paths:
                    subprocess.run([luac, "-p", path], check=True)
                print(f"PASS: {name} ({len(paths)} Lua files parsed)")
            elif paths:
                flags = ["--verify"] if args.action == "format" else ["--check"]
                subprocess.run([os.environ.get("STYLUA", "stylua"), *flags, *paths], check=True, cwd=ROOT)
        elif args.action == "lint":
            subprocess.run([os.environ.get("WOWLUA_LS", "wowlua_ls"), "check", root], check=True)
        elif args.action == "test":
            lua = os.environ.get("LUA") or shutil.which("lua5.1") or shutil.which("lua")
            if not lua:
                parser.error("Install Lua 5.1 or set LUA to its executable")
            selected = os.getenv("SUITE", "").lower()
            for file in select_suites(suites, selected):
                subprocess.run([lua, "packages/test-kit/src/run.lua", name, file], check=True, cwd=ROOT)
        elif args.action == "package":
            target = ROOT / "dist" / f"{name}.zip"
            target.parent.mkdir(exist_ok=True)
            with ZipFile(target, "w", ZIP_DEFLATED) as archive:
                for file in files:
                    archive.write(root / file, f"{name}/{file}")
            print(target)
        else:
            print(f"OK: {name} ({len(files)} runtime files)")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        raise SystemExit(str(error))
