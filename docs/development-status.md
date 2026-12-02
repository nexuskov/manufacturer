# Development status

## Phase 00 — Audit and contracts

Preserved the existing native catalogue, manifest discovery, RED4ext bridge, and attach-time TweakDB validation. Reviewed MURDERBUX's strict compiler foundation, M1 Arc's Windows pipeline, and CP2077's package checks. The research repositories remain independent of KOV runtime.

`AGENTS.md`, `architecture.md`, `roadmap.md`, `registration.md`, `compatibility.md` and `testing.md` define ownership, stable keys, the planned save/order lifecycle, and validation procedures.

## Phase 01 — Build and compiler infrastructure

`CMakeLists.txt` pins the JSON dependency by commit. `CMakePresets.json` defines Linux and Windows x64 builds. The native workflow keeps path filters and cancels superseded runs. `tools/package_core.py` validates the PE x64 DLL header, checks ZIP members and contents, and prints file hashes. Its valid-header and invalid-input fixtures exercised archive layout and rejection. The foundation Windows CI run passed the x64 DLL build, catalogue regression and real ZIP verification (run 46792167288).

`tools/validate_scripts.py` ran strict lint and compilation on the actual Core scripts with REDscript CLI 1.0.2. Both reported zero warnings and errors. The test used the MURDERBUX reference bundle with SHA-256 `b78043064ae90fb80861b0d885d1c8dbcd22070f1db71f20664d19f2d83c4aac`. Its game version needs independent confirmation. The missing-bundle test failed as expected.

## Phases 02 and 03 — Registration and catalogue foundation

`series-manifest-v1.schema.json`, `src/catalogue.*`, `src/plugin.cpp` and `r6/scripts/KOV` extend the existing v1 contract with optional presentation metadata, stable-key filtering, generic categories, flagship flags, and fail-closed requirement handling. Core bounds manifest reads and clears record availability on script-system detach. Regression tests in `tests/catalogue_tests.cpp` cover compatibility with the earlier manifest, unrelated series, collisions, reused quality records, fallback names, category filtering, and unsupported requirements. The Linux catalogue regression passed.

Verify DLL loading, registration, and availability across game save transitions using the [runtime smoke procedure](testing.md). Localization and artwork metadata await storefront resolution, and nonempty requirements remain unsupported until Core has verified evaluators.

## Phase 04 — Save-bound storage foundation

`r6/scripts/KOV/OrderStore.reds` adds a save-scoped ScriptableSystem with schema v1 and a zero-to-v1 migration for untouched saves. It keeps incompatible or malformed saves intact and reports recovery required. Order snapshots reserve immutable identity, record, quality, price and creation fields alongside delivery and financial evidence. Manifest tokens use persistent byte arrays because the compiler rejects persistent String fields. Attach validates the store. Restore and detach clear transient readiness.

Strict lint and compilation passed on the Core storage implementation and a temporary copy with `tests/order-store-smoke/seed.patch` applied. No save behavior has been tested inside the game. Follow the [save-bound smoke test](testing.md) to verify restart, isolation, older saves and missing series before connecting real payment or collection.

## Next milestone

After the save-bound smoke test, wire catalogue-backed quotations, payment and reconciliation into the store. Delivery, storefront, independent-series acceptance and release are pending.

## Phase 05 — Offline commerce foundation

`src/commerce.*` and `tests/commerce_tests.cpp` add catalogue-backed quotation and a deterministic order transition model. Quotes carry a stable product key, quality, priced record and session. Confirmation uses a Core-held quote and rechecks the current catalogue and trusted funds. Future UI callbacks should identify a stored quotation by opaque ID. No live quote store or UI endpoint exists yet.

The model rejects invalid transitions and repeat effects on the same order. Charging, refunding, and collecting enter uncertain states before confirmation. An uncertain effect recovered after interruption freezes the order for explicit reconciliation. This guard assumes a trusted caller with serialized access. Durable operation IDs, duplicate checkout protection across orders, restore mapping and world-state reconciliation remain integration work. The native target is independent of the DLL and calls no game APIs.

The persistence test and restoration ZIPs use PR #6 commit `0967ad4`. Both archives contain only the script overlay and sit outside the production packaging inputs. See [testing](testing.md) and [bundle provenance](compatibility.md) before enabling real transactions.
