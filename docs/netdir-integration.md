# NETdir integration and acceptance

Core adds a KOV link to the vanilla NETdir home page and handles the dedicated `NETdir://kov.manufacturer` address. The browser builds the directory, catalogue and product details from Core's manifest-backed API and reads history from KOVOrderStore. Routes other than KOV's use the game's existing navigation. KOV discards unspent quotes when its panel closes. No external browser framework is used.

The existing native quote book and transaction states back the live path. Before a charge, Core verifies the current player, current session, balance, quote and a registered SMS slot. A collection operation revalidates the purchased record and player state. The live adapter accepts success only when the game API and observed quantity delta agree. Ambiguous results enter recovery and the effect is never automatically replayed. A session-scoped callback evaluates deadlines against game time and resumes after attaching to a save. Older simulated and seeded orders remain readable. The live action requires a live order.

## Gates before an integrated build

- The live effect switch remains closed. Review the observed money and item quantity contracts on the target game version, including nonstacking or dynamically upgraded items. Close the outstanding save-isolation and reconciliation requirements in the consolidated test before allowing ordinary-save use.
- Install a compatible ArchiveXL release and verify that the packaged KOV contact, delivery conversation and localized reusable `ready` message register in the game. WolvenKit cooking and archive extraction have passed. Runtime registration and phone presentation remain unverified. The reusable ID avoids per-order journal slots. The save-bound notification claim prevents automatic replay following ambiguous activation.
- Record the verified game and framework versions and stock script-bundle hash using [compatibility](compatibility.md). Strict compilation against the reference validates signatures, while game loading, UI behavior and effect semantics require the target installation.

## One end-to-end playtest

Once a complete test build has the resource and guarded live path, use disposable saves. Verify the KOV link on NETdir, back navigation and an unaffected vanilla site. Start with zero series, then install the two independent JSON files under `tests/integration/series` into `red4ext/plugins/KOV/series` and confirm both appear on the same Core DLL. Test each independently as well as together. Verify product details and quote price, reject an unaffordable purchase, then place an affordable order and confirm an exact one-time eddy delta.

In the same run, verify the in-transit and ready states when game time advances, the localized delivery SMS in the phone journal, reuse its ID on a later delivery, and check that reloading does not replay a claimed notification, and a single addition of the correct item at collection. Exercise repeat input, a removed record and an uncertain effect. Ensure blocked or uncertain operations cannot duplicate charging or granting. Save, restart and verify history. Load a second character and a pre-purchase save and verify that the order and journal state are isolated. Restore the purchasing save and check both again. Keep the fixture series outside production packages.

GitHub Actions runs Windows build and regressions on relevant pull requests. A manually requested build uploads the single game-root ZIP as a raw artifact. No partial playtest package is published for this milestone.

## Diagnostics

Inspect `red4ext/logs/kov-*.log`. `KOV_COMMERCE` records payment and collection intent, their classified results, delivery readiness, and journal activation outcomes by order ID. For payment and collection results, detail 1 means the API result and observed quantity delta agreed, -1 means Core stopped before requesting the effect, and 0 means the result is uncertain. `KOV_RECOVERY_REQUIRED` identifies an order frozen for reconciliation. Preserve the affected save and compare in-game balances or inventory and the operation log before making any correction. Core does not automatically retry ambiguous effects.

The integration branches do not publish partial builds while the live gate remains closed.
