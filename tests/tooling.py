"""Exercise a second independent add-on without changing the working tree."""
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from zipfile import ZipFile

source = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    for folder in ("src", "tools", "tests"):
        shutil.copytree(source / folder, root / folder, ignore=shutil.ignore_patterns("functional"))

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
    run("test")
    run("package")
    for name in ("goldmaker", "bagnotes"):
        with ZipFile(root / "dist" / f"{name}.zip") as archive:
            assert not any(".wowluarc" in path for path in archive.namelist())
            assert archive.testzip() is None
            assert f"{name}/{name}.toc" in archive.namelist()
            assert all(p.startswith(name + "/") for p in archive.namelist())
    folder = root / "src/bagnotes"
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
