"""Package or verify the additive development checkout game-root ZIP."""
import argparse
import hashlib
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile


ROOT = Path(__file__).resolve().parents[1]
FIXTURE = ROOT / "tests/dev-checkout/game-root"
ENTRIES = (
    "bin/x64/plugins/cyber_engine_tweaks/mods/KOVDevCheckout/init.lua",
    "r6/scripts/KOVDevCheckout/Checkout.reds",
    "red4ext/plugins/KOV/series/kov.dev-checkout.json",
)


def verify_development(path):
    if path.stat().st_size == 0:
        raise ValueError(f"empty archive: {path}")
    with ZipFile(path) as archive:
        if archive.testzip() is not None or archive.namelist() != list(ENTRIES):
            raise ValueError("development ZIP layout or integrity check failed")
        for entry in ENTRIES:
            data = archive.read(entry)
            if not data or data != (FIXTURE / entry).read_bytes():
                raise ValueError(f"empty or mismatched payload: {entry}")
            print(f"{len(data)} bytes  {entry}")
    print(f"{hashlib.sha256(path.read_bytes()).hexdigest()}  {path.name}")


def verify_core(path):
    with ZipFile(path) as archive:
        files = set(archive.namelist())
        required = {"red4ext/plugins/KOV/KOV.dll", "r6/scripts/KOV/Native.reds",
                    "r6/scripts/KOV/OrderStore.reds"}
        if archive.testzip() is not None or not required <= files:
            raise ValueError("matching Core ZIP is incomplete")
        if any(not name.startswith(("red4ext/plugins/KOV/", "r6/scripts/KOV/")) for name in files):
            raise ValueError("unexpected file in production Core ZIP")
        if any(name.startswith("red4ext/plugins/KOV/series/") for name in files):
            raise ValueError("series fixture in production Core ZIP")
        for entry in sorted(required):
            if not archive.read(entry):
                raise ValueError(f"empty Core file: {entry}")
            print(f"Core verified  {entry}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--verify-only", action="store_true")
    parser.add_argument("--core", type=Path)
    args = parser.parse_args()
    if not args.verify_only:
        args.archive.parent.mkdir(parents=True, exist_ok=True)
        with ZipFile(args.archive, "w", ZIP_DEFLATED) as archive:
            for entry in ENTRIES:
                archive.write(FIXTURE / entry, entry)
    verify_development(args.archive)
    if args.core:
        verify_core(args.core)


if __name__ == "__main__":
    main()
