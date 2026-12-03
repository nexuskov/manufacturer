# Testing

## Native

Use CMake 3.25+, a C++20 compiler and Git. On Linux run `cmake --preset linux-dev`, `cmake --build --preset linux-dev` and `ctest --preset linux-dev`. On Windows use the same commands with `windows-x64` and Visual Studio 2022. The Windows GitHub Actions workflow runs the native test and package checks on matching pull-request changes or manual dispatch.

## Semantic REDscript

The Windows packaging workflow requires the [strict CLI and runtime SCC checks](compilers.md). For local semantic validation, use the reference `redscript-cli` with strict `lint` and `compile` support. The MURDERBUX compiler foundation workflow builds it with `cargo +stable build --locked -p redscript-cli` from its `learning/redscript` directory. Supply the executable and a compatible vanilla `final.redscripts` from a private local game installation. Record the game version and bundle SHA-256 when testing release compatibility. Keep the bundle local.

```sh
python tools/validate_scripts.py --compiler /path/to/redscript-cli --bundle /path/to/final.redscripts
```

Pass `--dependency /path/to/framework/r6/scripts` once per required framework source tree. The tool stages each tree separately and compiles them together. Missing files, compiler errors and missing output fail the check. The generated bundle is temporary and never goes into a mod ZIP.

## Package and game checks

After a Windows build, run `python tools/package_core.py --dll build/windows-x64/Release/KOV.dll --output package/KOV-Core-windows-x64.zip`. Packaging checks PE architecture and type, expected file paths and archive contents, and prints each packaged file's SHA-256. It does not check game loading or ABI compatibility.

For a runtime smoke test, extract the package to a clean game root. Launch with zero series and confirm KOV initializes. Install a development manifest with valid records and another with a missing record, restart, and confirm discovery and per-product diagnostics on player attach. Load another save and validate again. Record game and framework versions and relevant KOV log entries.

## Save-bound order smoke test

Use the Windows Core build from commit `0967ad4` (Actions run [46792735348](https://github.com/nexuskov/manufacturer/actions/runs/46792735348)) and the two matching overlay ZIPs. The Windows build artifact contains the game-root ZIP. The TEST and RESTORE ZIPs each contain only `r6/scripts/KOV/OrderStore.reds`.

The game root is the **Cyberpunk 2077** folder containing `bin`, `r6`, and `red4ext`. Exit the game completely before extracting any ZIP. Extract into that folder and accept the overwrite prompt for `r6/scripts/KOV/OrderStore.reds`. If asked to create a new folder instead, verify that you selected the game root and installed the Core build first.

1. With the unmodified Core installed, use two disposable characters A and B. Create a manual save for each. Keep A's original save. Expect `KOV order store ready: 0 orders` after attaching to either character. Note A's eddies and inventory.
2. Exit the game. Install the **TEST** ZIP. Launch and load **only A's** original save. The fixture automatically seeds every empty store it encounters. Expect `KOV order store ready: 1 orders`. Make a new manual save for A and exit.
3. Install the **RESTORE** ZIP before launching again. Load A's seeded save and expect `KOV order store ready: 1 orders` with eddies and inventory unchanged. Load B's save, then A's original save. Each should report `KOV order store ready: 0 orders`. Load A's seeded save again and expect `1 orders`.
4. Run without registered series for this smoke test. Report the game version, expected and actual counts, and whether A's eddies or inventory changed. Discard the seeded test save when finished. Keep the RESTORE script installed.

Find KOV messages in the newest `<game root>/red4ext/logs/kov-*.log`. The loader writes to `<game root>/red4ext/logs/red4ext-*.log`. If KOV lines are missing, confirm RED4ext logs at info level, check the loader for DLL errors, and check `<game root>/r6/logs/redscript_rCURRENT.log` for script errors. `KOV_RECOVERY_REQUIRED order storage schema or data could not be validated` is a test failure. Capture the KOV and relevant loader or compiler lines and keep the disposable saves available for diagnosis.

The fixture changes test save data without charging or granting items. The production packager reads only the tracked Core script directory. The fixture patch and overlays live outside that directory.
