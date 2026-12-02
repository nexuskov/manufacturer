"""Strictly compile Core and any explicitly supplied framework source trees."""
import argparse
from pathlib import Path
import shutil
import subprocess
import tempfile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", required=True, type=Path)
    parser.add_argument("--bundle", required=True, type=Path)
    parser.add_argument("--dependency", action="append", default=[], type=Path)
    args = parser.parse_args()
    compiler = args.compiler.resolve()
    bundle = args.bundle.resolve()
    if not compiler.is_file():
        parser.error(f"REDscript CLI unavailable: {compiler}")
    if not bundle.is_file() or bundle.stat().st_size < 1_000_000:
        parser.error(f"compatible vanilla script bundle required: {bundle}")
    core = Path(__file__).resolve().parents[1] / "r6/scripts/KOV"
    sources = [core, *args.dependency]
    for source in sources:
        if not source.is_dir() or not any(source.rglob("*.reds")):
            parser.error(f"no REDscript sources in {source}")

    with tempfile.TemporaryDirectory(prefix="kov-redscript-") as directory:
        staged = Path(directory) / "sources"
        output = Path(directory) / "compiled.redscripts"
        for index, source in enumerate(sources):
            shutil.copytree(source, staged / str(index))
        options = ["-s", str(staged), "-b", str(bundle)]
        subprocess.run([compiler, "lint", *options], cwd=directory, check=True)
        subprocess.run([compiler, "compile", *options, "-o", str(output)],
                       cwd=directory, check=True)
        if not output.is_file() or output.stat().st_size == 0:
            raise SystemExit("semantic compile did not produce an output bundle")


if __name__ == "__main__":
    main()
