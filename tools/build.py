"""Makes the folder for the game and the zip for download in build/, from src/.

    python tools/build.py             writes to build/
    python tools/build.py --install   then also copies it into the mod folder of the game (close the game first)
"""
import json
import shutil
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC, OUT, MOD = ROOT / "src", ROOT / "build", "yayoi-mcm"


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    version = json.loads((SRC / "mod.json").read_text(encoding="utf-8"))["version"]
    target = OUT / MOD
    if target.exists():
        shutil.rmtree(target)
    target.mkdir(parents=True)
    for path in sorted(SRC.iterdir()):
        (target / path.name).write_bytes(path.read_text(encoding="utf-8").replace("{VERSION}", version).encode("utf-8"))
    (target / "LICENSE.txt").write_bytes((ROOT / "LICENSE").read_text(encoding="utf-8").encode("utf-8"))
    for name in ("yayoi-mcm-sample", "yayoi-mcm-wrong-sample"):         # for testing, not in the zip
        sample = OUT / name
        shutil.rmtree(sample, ignore_errors=True)
        shutil.copytree(ROOT / "sample" / name, sample)
        shutil.copy(ROOT / "template" / "mcm.lua", sample)
    package = OUT / f"{MOD}-{version}.zip"
    with zipfile.ZipFile(package, "w", zipfile.ZIP_DEFLATED) as z:
        for path in sorted(target.iterdir()):
            z.write(path, path.relative_to(OUT).as_posix())
    print(f"Written: build/{MOD}/ and build/{package.name}")
    if "--install" in sys.argv:
        config = ROOT / "local" / "config.local.json"
        if not config.exists():
            sys.exit('Write { "install_to": "C:/.../~mods/Infinifusion" } to local/config.local.json.')
        folder = Path(json.loads(config.read_text(encoding="utf-8"))["install_to"])
        if not folder.is_dir():
            sys.exit(f"Folder not found: {folder}")
        shutil.copytree(target, folder / MOD, dirs_exist_ok=True)
        print(f"Copied into the game: {folder / MOD}")


main()
