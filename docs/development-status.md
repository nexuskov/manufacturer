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

Strict lint and compilation passed on the Core storage implementation and a temporary copy with `tests/order-store-smoke/seed.patch` applied. **In-game restart persistence passed on 2 December 2026.** Both uploaded REDscript logs report compilation complete and successful output to `final.redscripts.modded`. The two KOV logs show Core 0.1.0 initializing with zero products. The 03:37 launch logged zero orders on both attaches and the 03:40 launch logged one order on both attaches. The tester reports zero before TEST, one after seeding, and one after installing RESTORE and restarting with the original script. The logs corroborate the zero/one counts and successful initialization. The TEST/RESTORE installation sequence comes from the tester's report.

Save isolation remains unverified. With RESTORE installed, load character B and A's older pre-seed save and confirm zero orders, then return to A's seeded save and confirm one. See the [save-bound smoke test](testing.md). Currency and inventory integration remain gated on that result. The supplied logs do not establish the stock script bundle's game version.

## Next milestone

After save isolation is verified, wire catalogue-backed checkout, payment and reconciliation into the store. Delivery, storefront, independent-series acceptance and release are pending.

## Phase 05 — Offline commerce foundation

`src/commerce.*` and `tests/commerce_tests.cpp` add catalogue-backed quotation and a deterministic order transition model. Quotes carry a stable product key, quality, priced record and session. Confirmation uses a Core-held quote and rechecks the current catalogue and trusted funds. Future UI callbacks should identify a stored quotation by opaque ID. The offline quote book issues bounded opaque IDs, consumes an accepted quote once, and invalidates outstanding quotes across sessions. A valid quote with insufficient funds can be retried while it remains current. There is no game-facing UI endpoint.

The model rejects invalid transitions and repeat effects on the same order. Charging, refunding, and collecting enter uncertain states before confirmation. In-memory attempt numbers reject late confirmations from earlier retries. An uncertain effect recovered after interruption freezes the order for explicit reconciliation. This guard assumes a trusted caller with serialized access. Single-use IDs prevent accepting the same in-memory quote twice. Durable operation IDs, durable checkout deduplication, restore mapping and world-state reconciliation remain integration work. The native target is independent of the DLL and calls no game APIs.

The persistence test and restoration ZIPs use PR #6 commit `0967ad4`. Both archives contain only the script overlay and sit outside the production packaging inputs. See [testing](testing.md) and [bundle provenance](compatibility.md) before enabling real transactions.

## Development checkout playtest

`tests/dev-checkout/game-root` is an additive game-root overlay with one independently registered development manifest, a generic checkout and game-time parcel script, and an optional CET overlay. The script revalidates the selected stable key, record, price and test balance at confirmation. Its development ledger derives balance from accepted orders and keeps delivery deadlines and collected receipts per save. It calls no real currency or inventory mutation API and leaves the original Core order store in place. The script is an integration harness. The offline C++ commerce model remains the production foundation.

Strict REDscript lint and compilation against the reference bundle passed. The Lua overlay smoke test passed with stubbed game APIs. The development archive is packaged separately from Core. Follow the [playtest](dev-checkout.md) to verify game timing, collection, restart and isolation of both the development receipts and Core orders before enabling real effects.
