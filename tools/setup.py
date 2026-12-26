"""Install verified development tools locally. Nothing here goes into WoW."""
import hashlib
import platform
from pathlib import Path
import shutil
import subprocess
import tempfile
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
TOOLS = ROOT / ".tools"
LUA = "5.1.5"
LS = "1.1.1"
# SHA-256 values from the Lua release and wowlua-ls release checksums.txt.
LUA_HASH = "2640fc56a795f29d28ef15e13c34a47e223960b0240e8cb0a82d9b0738695333"
LS_HASHES = {
    "aarch64-apple-darwin": "0fe46c2c00370c241774b5d8a146a4718f246d738ba49a9a11030a5c146cb949",
    "aarch64-unknown-linux-gnu": "b931bf038a9f50231a04d86784e27e07efb70e5a28ab3da85e3b0c200401d195",
    "x86_64-apple-darwin": "2be02375cfdd8190fdfaaeb2790b62cf2aa979564c4c6119175114d909445907",
    "x86_64-unknown-linux-gnu": "791ff790e08c0f873b3686ccfc34b26a1b6f6e9a39ec5898d4e4bd0696080fef",
}


STYLUA = "2.7.0"
STYLE_HASHES = {
    "linux-aarch64": "c5e4b625c4b2c64ba12b43e3ad762c379c8d61610e144500c29a35547eb83c32",
    "linux-x86_64": "0614b17b21f02f8ac6f39723c5a2f1920c3421ecefa4e5a79e0e7a871d821849",
    "macos-aarch64": "34490cc709eecb943296cd4604580a723d875d456a61cf7403875bfd49e486dc",
    "macos-x86_64": "c09647cf6c73b12f943b9423503663e5dc993ba9962fb844e515616aaa595e6d",
}


def download(url, path, checksum):
    subprocess.run(["curl", "-fsSL", "--retry", "3", url, "-o", path], check=True)
    if hashlib.sha256(path.read_bytes()).hexdigest() != checksum:
        raise SystemExit(f"Checksum mismatch for {url}")


def install(tmp):
    arch = platform.machine().lower().replace("arm64", "aarch64")
    target = arch + {"Linux": "-unknown-linux-gnu", "Darwin": "-apple-darwin"}.get(platform.system(), "")
    if target not in LS_HASHES:
        raise SystemExit("Use Linux, macOS or WSL on x86_64 or arm64 for make setup.")
    lua_dir = TOOLS / f"lua-{LUA}"
    if not all((lua_dir / name).is_file() for name in ("lua", "luac")):
        print(f"Building Lua {LUA}", flush=True)
        archive = tmp / "lua.tar.gz"
        download(f"https://www.lua.org/ftp/lua-{LUA}.tar.gz", archive, LUA_HASH)
        subprocess.run(["tar", "-xzf", archive, "-C", tmp], check=True)
        src = tmp / f"lua-{LUA}" / "src"
        subprocess.run(["make", "-s", "-C", src, "generic"], check=True)
        lua_dir.mkdir(exist_ok=True)
        for name in ("lua", "luac"):
            shutil.copy2(src / name, lua_dir / name)
    binary = TOOLS / f"wowlua_ls-{LS}"
    if not binary.exists() or hashlib.sha256(binary.read_bytes()).hexdigest() != LS_HASHES[target]:
        print(f"Installing wowlua-ls {LS}", flush=True)
        url = f"https://github.com/TradeSkillMaster/wowlua-ls/releases/download/v{LS}/wowlua_ls-{target}"
        download(url, tmp / "ls", LS_HASHES[target])
        (tmp / "ls").chmod(0o755)
        (tmp / "ls").replace(binary)


    flavor = ("macos-" if platform.system() == "Darwin" else "linux-") + arch
    style = TOOLS / f"stylua-{STYLUA}-{flavor}"
    if not style.exists():
        print(f"Installing StyLua {STYLUA}", flush=True)
        url = f"https://github.com/JohnnyMorganz/StyLua/releases/download/v{STYLUA}/stylua-{flavor}.zip"
        download(url, tmp / "style.zip", STYLE_HASHES[flavor])
        with ZipFile(tmp / "style.zip") as archive:
            (tmp / "stylua").write_bytes(archive.read("stylua"))
        (tmp / "stylua").chmod(0o755)
        (tmp / "stylua").replace(style)

    for name, path in {"lua": lua_dir / "lua", "luac": lua_dir / "luac",
                       "wowlua_ls": binary, "stylua": style}.items():
        link = TOOLS / name
        if not link.is_symlink() or link.resolve() != path:
            (tmp / name).symlink_to(path.relative_to(TOOLS))
            (tmp / name).replace(link)


if __name__ == "__main__":
    TOOLS.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=TOOLS) as temp:
        install(Path(temp))
