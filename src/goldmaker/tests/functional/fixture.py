"""Make a disposable simulator archive. Never write under dist/."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

root = Path(__file__).resolve().parents[4]
target = root / ".tools" / "goldmaker-uiforever.zip"
target.parent.mkdir(exist_ok=True)
with ZipFile(root / "dist/goldmaker.zip") as clean, ZipFile(target, "w", ZIP_DEFLATED) as preview:
    for name in clean.namelist():
        if not name.startswith("goldmaker/") or "uiforever" in name:
            raise ValueError(f"Unexpected file in game package: {name}")
        data = clean.read(name)
        if name.endswith(".toc"):
            lines = [line for line in data.splitlines() if not line.startswith(b"## SavedVariables")]
            data = b"\n".join([*lines, b"uiforever.lua", b""])
        preview.writestr(name, data)
    preview.write(Path(__file__).with_name("uiforever.lua"), "goldmaker/uiforever.lua")
