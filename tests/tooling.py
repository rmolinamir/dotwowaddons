"""Exercise a second independent add-on without changing the working tree."""
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from zipfile import ZipFile

source = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    for folder in ("src", "tools", "packages"):
        shutil.copytree(source / folder, root / folder, ignore=shutil.ignore_patterns("functional", "node_modules", "test-results"))

    shutil.copy2(source / "stylua.toml", root)

    def run(*args, success=True):
        result = subprocess.run([sys.executable, "tools/addons.py", *args], cwd=root,
                                capture_output=True, text=True)
        output = result.stdout + result.stderr
        assert (result.returncode == 0) == success, (args, output)
        return output

    run("new", "bagnotes")
    run("new", "bagnotes", success=False)
    run("new", "../escape", success=False)
    assert "PASS: bagnotes > loads in manifest order" in run("test")
    package = root / "src/bagnotes"
    manifest = json.loads((package / "package.json").read_text())
    assert manifest["name"] == "@dotwowaddons/bagnotes"
    assert manifest["devDependencies"]["@dotwowaddons/test-kit"] == "workspace:*"
    suite = package / "tests/unit/run.lua"
    original = suite.read_text()
    suite.write_text(original.replace('expect(addon.name).toBe("bagnotes")', 'expect(addon.name).toBe("wrong")'))
    failure = run("test", "bagnotes", success=False)
    assert "FAIL: bagnotes > loads in manifest order" in failure
    assert 'Expected "bagnotes" to be "wrong"' in failure
    suite.write_text(original.replace("finish()", """
it("captures failures in providers", function()
    pcall(function() expect(1).toBe(2) end)
end)
finish()
"""))
    assert "Expected 1 to be 2" in run("test", "bagnotes", success=False)
    suite.write_text(original.replace("finish()", """
local calls = 0
describe("hooks", function()
    beforeEach(function() calls = calls + 1 end)
    it("runs setup", function() expect(calls).toBe(1) end)
    it("runs setup again", function() expect(calls).toBe(2) end)
end)
it("resets group hooks", function() expect(calls).not_.toBe(3) end)
finish()
"""))
    run("test", "bagnotes")
    suite.write_text(original)
    run("package")
    for name in ("goldmaker", "bagnotes"):
        with ZipFile(root / "dist" / f"{name}.zip") as archive:
            assert not any(".wowluarc" in path for path in archive.namelist())
            assert not any("/tests/" in path or path.endswith("package.json") for path in archive.namelist())
            assert archive.testzip() is None
            assert f"{name}/{name}.toc" in archive.namelist()
            assert all(p.startswith(name + "/") for p in archive.namelist())
    folder = package / "src"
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
    assert (root / "dist/goldmaker.zip").exists()
    (folder / "bagnotes.toc").write_text("../goldmaker/Main.lua\n")
    run("package", "bagnotes", success=False)
    run("check", "goldmaker")
print("PASS: isolated packages, syntax errors, API diagnostics, formatting and path checks")
