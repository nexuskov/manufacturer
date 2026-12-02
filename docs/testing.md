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

## Save-bound order smoke test

Use disposable characters and retain a pre-test save for each. The development seed writes a fake paid order without touching inventory or currency. Never use it on a normal playthrough or distribute it with Core.

1. With the unmodified Core package, create empty saves for characters A and B. Confirm each attaches with `KOV order store ready: 0 orders` in the RED4ext plugin log.
2. Stage a copy of `r6/scripts/KOV` under `r6/scripts` in a temporary game-root layout. From that layout run `git apply --unidiff-zero /path/to/manufacturer/tests/order-store-smoke/seed.patch`. Install this copy of `OrderStore.reds` over the matching file for the test only.
3. Launch, load A only, confirm `1 orders` in the log and create a new save. Exit and restore the unmodified Core scripts.
4. Restart and load A's seeded save. Confirm one order is validated. Load B's save and then A's earlier save. Confirm both show zero orders. Reload A's seeded save and confirm one order again.
5. Check that the seeded save still validates with no series installed and that no inventory or currency changed. Record the game build, RED4ext version, log excerpts and results. Discard the seeded save and keep the unmodified scripts installed.

This fixture exercises persistence, save isolation and the snapshot validator. Checkout, refunds and collection need their own tests once implemented.
