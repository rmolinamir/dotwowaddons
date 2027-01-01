"""Exercise a second independent add-on without changing the working tree."""
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from zipfile import ZipFile

source = Path(__file__).resolve().parents[2]
with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    for folder in ("packages/addon-tools", "packages/test-kit/src"):
        shutil.copytree(source / folder, root / folder, ignore=shutil.ignore_patterns("node_modules", "__pycache__"))
    shutil.copy2(source / "stylua.toml", root)

    def run(*args, success=True):
        result = subprocess.run([sys.executable, "packages/addon-tools/addons.py", *args], cwd=root,
                                capture_output=True, text=True)
        output = result.stdout + result.stderr
        assert (result.returncode == 0) == success, (args, output)
        return output

    run("new", "mailnotes")
    run("new", "bagnotes")
    run("new", "bagnotes", success=False)
    run("new", "../escape", success=False)

    # A pull that renames a workspace leaves ignored build products at its former path.
    previous = root / "src/oldname"
    (previous / "node_modules").mkdir(parents=True)
    (previous / "test-results").mkdir()
    assert "oldname" not in run("check")
    run("check", "oldname", success=False)
    (previous / "src").mkdir()
    assert "oldname" in run("check", success=False)
    (previous / "src").rmdir()

    assert "PASS: bagnotes/Main > loads in manifest order" in run("test")
    package = root / "src/bagnotes"
    manifest = json.loads((package / "package.json").read_text())
    assert manifest["name"] == "@dotwowaddons/bagnotes"
    assert manifest["devDependencies"]["@dotwowaddons/test-kit"] == "workspace:*"
    suite = package / "src/Main.test.lua"
    original = suite.read_text()
    suite.write_text(original.replace('expect(addon.name).toBe("bagnotes")', 'expect(addon.name).toBe("wrong")'))
    failure = run("test", "bagnotes", success=False)
    assert "FAIL: bagnotes/Main > loads in manifest order" in failure
    assert 'Expected "bagnotes" to be "wrong"' in failure
    suite.write_text(original)
    folder = package / "src"
    toc = folder / "bagnotes.toc"
    original_toc = toc.read_text()
    toc.write_text(original_toc + "Main.test.lua\n")
    assert "Main.test.lua" in run("package", "bagnotes", success=False)
    (folder / "Nested").mkdir()
    nested = folder / "Nested/Part.lua"
    nested.write_text("local _, addon = ...\naddon.part = true\n")
    toc.write_text("\ufeff# first.lua\n" + original_toc + "# skip.lua\n  Nested\\Part.lua  \n")
    extra = folder / "Nested/Part.test.lua"
    extra.write_text(original.replace("addon.name", "addon.part").replace('toBe("bagnotes")', "toBe(true)"))
    assert "PASS: bagnotes/Nested/Part" in run("test", "bagnotes")
    extra.write_text("local broken = )\n")
    assert "Part.test.lua" in run("syntax", "bagnotes", success=False)
    extra.unlink()
    run("package")
    for name in ("mailnotes", "bagnotes"):
        with ZipFile(root / "dist" / f"{name}.zip") as archive:
            assert not any(path.endswith((".wowluarc.json", ".test.lua")) for path in archive.namelist())
            assert not any("/tests/" in path or path.endswith("package.json") for path in archive.namelist())
            assert archive.testzip() is None
            assert f"{name}/{name}.toc" in archive.namelist()
            assert all(p.startswith(name + "/") for p in archive.namelist())
    for action in ("syntax", "lint", "format-check"):
        run(action, "bagnotes")
    main = folder / "Main.lua"
    main.write_text("local broken = )\n")
    assert "Main.lua" in run("syntax", "bagnotes", success=False)
    main.write_text('C_AuctionHouse.GetNumItemSearchResults("invalid")\n')
    assert "type-mismatch" in run("lint", "bagnotes", success=False)
    main.write_text("C_AuctionHous.GetOwnedAuctions()\n")
    assert "undefined-global" in run("lint", "bagnotes", success=False)
    main.write_text("local x=  true\n")
    run("format-check", "bagnotes", success=False)
    assert main.read_text() == "local x=  true\n"
    run("format", "bagnotes")
    run("format-check", "bagnotes")
    run("clean", "bagnotes")
    assert not (root / "dist/bagnotes.zip").exists()
    assert (root / "dist/mailnotes.zip").exists()
    (folder / "bagnotes.toc").write_text("../mailnotes/Main.lua\n")
    run("package", "bagnotes", success=False)
    run("check", "mailnotes")
print("PASS: isolated packages, syntax errors, API diagnostics, formatting and path checks")
