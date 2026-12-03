# NETdir integration and acceptance

Core adds a KOV link to the vanilla NETdir home page and handles the dedicated `NETdir://kov.manufacturer` address. The browser uses the approved Ink viewport layout for its manifest-backed series rail, catalogue and product details. Deliveries read the existing KOVOrderStore. Routes other than KOV's use the game's existing navigation. KOV discards unspent quotes when its panel closes. No external browser framework is used.

The existing native quote book and transaction states back the live path. Before a charge, Core verifies the current player, current session, balance, quote and a registered SMS slot. A collection operation revalidates the purchased record and player state. The live adapter accepts success only when the game API and observed quantity delta agree. Ambiguous results enter recovery and the effect is never automatically replayed. A session-scoped callback evaluates deadlines against game time and resumes after attaching to a save. Older simulated and seeded orders remain readable. The live action requires a live order.

## Development gate

Normal builds compile with the live capability off. A tagged acceptance build exposes a NETdir opt-in on disposable saves. The store resets that opt-in on restore and detach. Arm requires a valid session, player and registered ArchiveXL message. Money or inventory effects still pass the quote, order state and evidence checks.

## One end-to-end playtest

Use the tagged [development acceptance build and playtest instructions](gameplay-playtest.md) with disposable saves. Verify the KOV link on NETdir, back navigation and an unaffected vanilla site. Start with zero series, then install the two independent JSON files under `tests/integration/series` into `red4ext/plugins/KOV/series` and confirm both appear on the same Core DLL. Test each independently as well as together. Check the All cyberware, Flagships and per-series views, category filtering, ordering, and the same scroll position after returning from a product. Check a series with its own artwork, accent, branding and localization, then remove a translation or texture to exercise the fallbacks. Check that empty series and unavailable products remain browsable. Verify all tier labels and the quote price, reject an unaffordable purchase, then place an affordable order and confirm an exact one-time eddy delta.

In the same run, verify the in-transit and ready states when game time advances, the localized delivery SMS in the phone journal, reuse its ID on a later delivery, and check that reloading does not replay a claimed notification, and a single addition of the correct item at collection. Exercise repeat input, a removed record and an uncertain effect. Ensure blocked or uncertain operations cannot duplicate charging or granting. Save, restart and verify history. Load a second character and a pre-purchase save and verify that the order and journal state are isolated. Restore the purchasing save and check both again. Keep the fixture series outside production packages.

GitHub Actions runs Windows build and regressions on relevant pull requests. A manually requested build uploads the single game-root ZIP as a raw artifact. No partial playtest package is published for this milestone.

## Diagnostics

Inspect `red4ext/logs/kov-*.log`. `KOV_COMMERCE` records payment and collection intent, their classified results, delivery readiness, and journal activation outcomes by order ID. For payment and collection results, detail 1 means the API result and observed quantity delta agreed, -1 means Core stopped before requesting the effect, and 0 means the result is uncertain. `KOV_RECOVERY_REQUIRED` identifies an order frozen for reconciliation. Preserve the affected save and compare in-game balances or inventory and the operation log before making any correction. Core does not automatically retry ambiguous effects.

An explicit acceptance tag publishes one raw game-root ZIP with both fixtures. Production packaging excludes the fixtures and compiles with real effects locked.
