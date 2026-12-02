"""Create and verify the game-root ZIP from a Windows x64 Core build."""
import argparse
import hashlib
from pathlib import Path
import struct
import tempfile
from zipfile import ZIP_DEFLATED, ZipFile


ROOT = Path(__file__).resolve().parents[1]


def validate_dll(data):
    if len(data) < 64 or data[:2] != b"MZ":
        raise ValueError("KOV.dll has no DOS executable header")
    pe = struct.unpack_from("<I", data, 60)[0]
    if pe < 64 or pe + 26 > len(data) or data[pe:pe + 4] != b"PE\0\0":
        raise ValueError("KOV.dll has an invalid PE header")
    machine = struct.unpack_from("<H", data, pe + 4)[0]
    characteristics, magic = struct.unpack_from("<HH", data, pe + 22)
    if machine != 0x8664 or magic != 0x20B or not characteristics & 0x2000:
        raise ValueError("KOV.dll must be an x64 PE32+ DLL")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dll", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    dll = args.dll.read_bytes()
    validate_dll(dll)
    files = {
        "red4ext/plugins/KOV/KOV.dll": dll,
        "red4ext/plugins/KOV/LICENSE": (ROOT / "LICENSE").read_bytes(),
    }
    for script in sorted((ROOT / "r6/scripts/KOV").rglob("*.reds")):
        files[script.relative_to(ROOT).as_posix()] = script.read_bytes()
    for name in ("Native.reds", "CatalogueSystem.reds", "OrderStore.reds", "NETdir.reds"):
        if not files.get(f"r6/scripts/KOV/{name}"):
            raise ValueError(f"missing required Core script: {name}")
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=args.output.parent) as directory:
        candidate = Path(directory) / "package.zip"
        with ZipFile(candidate, "w", ZIP_DEFLATED) as archive:
            for name, data in files.items():
                archive.writestr(name, data)
        with ZipFile(candidate) as archive:
            if archive.testzip() is not None or archive.namelist() != list(files):
                raise ValueError("ZIP integrity or layout check failed")
            for name, data in files.items():
                if archive.read(name) != data:
                    raise ValueError(f"packaged contents differ: {name}")
                print(f"{hashlib.sha256(data).hexdigest()}  {name}")
        candidate.replace(args.output)


if __name__ == "__main__":
    main()
