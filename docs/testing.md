# Testing

## Native

Use CMake 3.25+, a C++20 compiler and Git. On Linux run `cmake --preset linux-dev`, `cmake --build --preset linux-dev` and `ctest --preset linux-dev`. On Windows use the same commands with `windows-x64` and Visual Studio 2022. The Windows GitHub Actions workflow runs the native test and package checks on matching pull-request changes or manual dispatch.

## Semantic REDscript

Use the reference `redscript-cli` with strict `lint` and `compile` support. The MURDERBUX compiler foundation workflow builds it with `cargo +stable build --locked -p redscript-cli` from its `learning/redscript` directory. Supply the executable and a compatible vanilla `final.redscripts` from a private local game installation. Record the game version and bundle SHA-256 when testing release compatibility. Keep the bundle local.

```sh
python tools/validate_scripts.py --compiler /path/to/redscript-cli --bundle /path/to/final.redscripts
```

Pass `--dependency /path/to/framework/r6/scripts` once per required framework source tree. The tool stages each tree separately and compiles them together. Missing files, compiler errors and missing output fail the check. The generated bundle is temporary and never goes into a mod ZIP.

## Package and game checks

After a Windows build, run `python tools/package_core.py --dll build/windows-x64/Release/KOV.dll --output package/KOV-Core-windows-x64.zip`. Packaging checks PE architecture and type, expected file paths and archive contents, and prints each packaged file's SHA-256. It does not check game loading or ABI compatibility.

For a runtime smoke test, extract the package to a clean game root. Launch with zero series and confirm KOV initializes. Install a development manifest with valid records and another with a missing record, restart, and confirm discovery and per-product diagnostics on player attach. Load another save and validate again. Record game and framework versions and relevant KOV log entries.
