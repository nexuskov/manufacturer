# Architecture

KOV.dll is the native manufacturer runtime (RED4ext SDK, C++20, CMake). REDscript owns game-facing integration; TweakXL and ArchiveXL own data and assets. No CET, Virtual Atelier, Virtual Atelier Delivery, Browser Extension Framework or M1 Arc dependency. Codeware will be evaluated for actual game-facing requirements, not duplicated blindly.

Current change: manifest discovery, native catalogue, stable product/quality identity, native RTTI bridge, per-player-attach TweakDB item record validation, logging and catalogue regression tests. Native API pattern and SDK pin follow the previously working M1 Arc implementation. Record validation follows the game API usage in the research library. No sample products shipped. No storefront, payment, shipping, SMS, upgrade recipes or persistent orders implemented yet.

Next integration: KOV-specific NETdir route and Ink catalogue using vanilla browser lifecycle hooks. Existing websites must continue to work. Orders must be save-bound, not global JSON; checkout must verify money and product availability and collection must not duplicate purchases. Native upgrade mechanics stay with individual series. Native code should not hold stale player pointers or call game APIs from arbitrary worker threads.

Research library: https://github.com/m1nsook/MURDERBUX/tree/main/learning (reference only; no vendored third-party mod assets). Aegis is independently distributed and depends on Core, never the reverse.

Build workflow runs only on native/script changes in PRs or manual dispatch. Windows build runs native unit tests, strict REDscript CLI v1.0.1 lint/compile, and the RED4ext runtime SCC v0.5.32 CLI compile before packaging. Both compilers use the pinned game script reference in MURDERBUX; bundles are temporary and never shipped. See [compiler validation](compilers.md). Runtime RTTI binding and actual gameplay still require an installed-game check.
