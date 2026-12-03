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

## Shared Core checkout playtest

The development UI now delegates to the same catalogue, native QuoteBook, transaction transition rules and save-bound KOVOrderStore intended for the production storefront. Core writes simulated orders into the existing order array, reserves uncertain charges, schedules delivery on game time, and rejects repeat collection. Interrupted effects enter recovery instead of replaying on attach. Added order fields default safely for old saves and old seeded records remain readable. The fixture has no persistent ledger and contains only a manifest, an adapter and the CET UI.

The service boundary gives a future NETdir controller the stable product key, opaque quote ID, price and order status. Scheduling currently advances on Core service reads during the playtest. NETdir pages, a production scheduling trigger, verified real adapters and reconciliation after a quarantined effect are pending. The live effects gate remains closed.

Strict REDscript lint and compile against the reference bundle, native regressions and the stubbed Lua UI smoke test cover the offline boundary. The historical build published the matching Core and development artifacts separately and downloaded them again to check their layouts. The [historical playtest](historical-checkout-playtest.md) verifies runtime delivery, restart and save isolation together.

## In-game shared checkout results

The tester confirmed repeated simulated checkout and collection through funds exhaustion. The uploaded logs show successful compilation and 1/1 resolved products. Order 3 entered recovery after an uncertain effect. The log does not identify the effect or show the subsequent recovery outcome. See [historical checkout evidence](historical-checkout-playtest.md) for the recorded coverage and unverified cases.

## NETdir integration in progress

Core now includes vanilla NETdir hooks for the KOV directory, series list, product details, quotes and save-backed order history. The existing Core store owns the staged real-effect adapters and game-time delivery callback. Live effects are disabled. The delivery notifier only activates an existing KOV journal entry. The ArchiveXL integration and cooked KOV resources are described below. No runtime NETdir, real-effect, SMS or save-isolation result is claimed. See the [consolidated acceptance procedure](netdir-integration.md).

## ArchiveXL delivery integration

The original KOV contact, delivery conversation and English localization were authored in the checked-in [WolvenKit project](../resources/KOV/README.md), cooked with CLI 9.1.1, then extracted and decoded to validate the archive. ArchiveXL registers the resources. The fixed per-order SMS slot scheme was removed. Core uses a reusable message ID with a persistent attempt claim on each order. Two independently registered development manifests now exercise the same native quote service in the regression suite. They remain outside production ZIP inputs.

Order diagnostics cover payment and collection intents and results, ready transitions, SMS outcomes and recovery. Confirmations now require successful state transitions before reporting success. Real effects remain locked pending the existing safety gate. In-game ArchiveXL registration, SMS deduplication, NETdir, world-state reconciliation and save isolation remain explicitly unverified.

## Controlled gameplay acceptance

The tagged Windows acceptance build includes NETdir, ArchiveXL resources and two manifest-only test series. Explicit opt-in is session-scoped and unavailable in production builds. Payment and collection retain the existing intent, evidence and recovery safeguards. Repeated SMS reset and activation and per-order deduplication are covered by the native policy regression. Actual game popup delivery, eddy and inventory changes, recovery, and save isolation remain pending the [single gameplay run](gameplay-playtest.md).

## NETdir storefront redesign

The ArchiveXL journal now supplies a `JournalInternetSite` and its page to the native NETdir grid. The browser registers only KOV's journal entries and leaves site enumeration and pagination to the game. The tile references the vanilla technical-ability icon. The Ink storefront uses opaque surfaces, large type, focusable controls with pointer hover feedback, a compact card layout, featured flagships, product details and tier controls, order totals and balances, and payment and delivery history. The development opt-in is under Playtest settings. Commerce and native manifest sources are unchanged.

The runtime compiler error was reproduced against the previous source using the upstream REDscript 0.5.32 CLI built from tag `v0.5.32`. The previous reference compiler accepted bare class parameters on the callback. Its success was insufficient evidence for the supported compiler. The explicit `ref<inkWidget>` and `ref<IScriptable>` signature, and the rest of Core, pass 0.5.32 lint and semantic compilation against the reference bundle. WolvenKit round-trip checks verified the site/page path and icon alongside the existing contact. Native NETdir grid placement, appearance, controller use, other-mod behavior and all transaction effects must still be checked in-game.

## Purchasing unblock and visual freeze

**Runtime-confirmed from the latest playtest**: ArchiveXL loads the KOV descriptor and merges its localization and journal; KOV resolves both products, appears in the native grid, and opens the storefront. Development arming was rejected twice. The old combined reason did not identify which guard fired. Vanilla AutoFixer and EZEstates resolve under `internet_sites`. The tester still sees no native frame on the KOV tile. The frame remains an unresolved visual defect and this patch makes no visual changes.

**Implemented**: After moving the authored website and its main-page path under `internet_sites`, KOV checks the corrected path without removing the known working grid provider. Arming reports capability, save readiness, active session, busy state, exact typed SMS paths, transaction system and player restrictions individually. The exact SMS contact/thread/message lookups match the notification path and no longer require a reverse lookup on an inactive entry. Tier 2 is accepted only for an active physical-device interaction with a nearby computer passed by the storefront. The same guard applies at charge and collection. Combat, death, braindance, higher tiers, duplicate-operation checks and uncertain-effect recovery remain protected.

**Compiler-verified**: REDscript 0.5.32 validates the new arming and effect paths. WolvenKit round-trip verification covers the new site/page paths and existing SMS hierarchy. In-game journal website registration, the cause of the earlier arming rejection, real purchasing, SMS and collection are pending runtime verification.


## Storefront prototype — 2 December 2026

The separate native Ink preview at `NETdir://kov.storefront-preview` reproduces the supplied HTML design. The tester confirmed the catalogue, series navigation, product details, hover/input, delivery selection, confirmation, simulated balance deduction and delivery tracking in-game. The preview does not exercise real currency, inventory, SMS or persistent Core orders.

- [Runtime-tested prototype commit](https://github.com/nexuskov/manufacturer/commit/8e1fd64da17b29c8273856c41d2282e26d38cf14) and [original prototype artifact](https://github.com/nexuskov/manufacturer/actions/runs/46836939679/artifacts/15582848006).
- [Viewport patch commit](https://github.com/nexuskov/manufacturer/commit/d8a1359414c0d762c788f0874c3b222ea38557be) and [viewport patch artifact](https://github.com/nexuskov/manufacturer/actions/runs/46838985394/artifacts/15584105497). Packaging passed; runtime confirmation is not recorded here.
- The prototype artifacts were delivered on separate commits, not integrated into Core's source or production package. Keep the preview independent until the UI milestone is complete.
- The next UI milestone is viewport width/height, native scrolling, readability and interaction. Artwork is placeholder and not a blocker. After UI acceptance, connect the existing series manifest registry (including series themes and artwork), then the existing commerce backend. Do not hardcode the example series in production.

The existing Core storefront is accessible, but the missing native tile frame is unresolved. The latest commerce arming/journal correction is compiler-verified, not yet runtime-verified. Save isolation and actual purchase-to-collection acceptance remain open.

## Repository consolidation

The stacked foundation, order store, commerce, historical checkout, NETdir and ArchiveXL PRs (#5–#10) are ancestors of the latest Core storefront/arming branch. Consolidate their cumulative history as a development baseline, not a production release. The older compiler CI PR #4 contains distinct automation changes; the native workflow still lacks an enforced semantic REDscript step, so do not mark that requirement completed until the CI changes are reconciled and verified. Do not merge the standalone UI prototype into Core yet.

## Approved Ink storefront integrated with Core

The production NETdir route now uses the approved Ink viewport layout
and reads series and products from the native catalogue. It builds the
series rail, Flagships view, category filter, cards and detail pages from
the registry. Series accents and localized branding are additive v1
manifest fields. Product quality choices, displayed prices, availability,
quotes and orders use the existing registry and order service. Production
packaging includes the integrated scripts and excludes all demo data and
acceptance manifests.

The Linux catalogue, commerce and independent-series tests passed. The
catalogue tests cover sorted enumeration, stable product indices, legacy
defaults, theme parsing, empty series and unavailable products. REDscript
0.5.32 lint and semantic compilation passed against the reference bundle,
both standalone and with the optional Browser Extension Framework
scripts, with zero warnings and errors. The manifest schema validated the
existing fixtures and an extended empty series. A header fixture verified
production and development package membership. It did not build a Windows
plugin. Windows build verification and the consolidated in-game acceptance
run remain pending.
