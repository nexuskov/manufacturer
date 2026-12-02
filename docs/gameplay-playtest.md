# KOV Manufacturer development acceptance

This build enables real Cyberpunk eddy and inventory operations only after an explicit opt-in in the current game session. Use disposable saves. The development DLL and two test manifests are for this playtest. Ordinary Core builds compile without the development capability and package neither manifest.

## Install

1. Close Cyberpunk. Install compatible RED4ext, REDscript and ArchiveXL, including their required dependencies. The KOV build does not use CET or a browser framework.
2. Remove these retired KOV development files if present: `r6/scripts/KOVDevCheckout/Checkout.reds`, `red4ext/plugins/KOV/series/kov.dev-checkout.json`, and `bin/x64/plugins/cyber_engine_tweaks/mods/KOVDevCheckout/init.lua`. This avoids a stale script or a duplicate record. Leave older KOV TEST or RESTORE overlays uninstalled.
3. Extract the single GitHub Actions ZIP directly into the game directory containing `bin`, `r6`, and `red4ext`. It installs the matching DLL and scripts, both ArchiveXL files under `archive/pc/mod`, and two independent series manifests.

## Find the website and enable effects

1. Load a disposable character with at least 210 eddies. Make a manual save before buying. Record the starting balance and quantities of Health Booster and the Bounce Back item.
2. Use the computer in V's **Megabuilding H10 apartment**, open **Net**, and return to the NETdir home page with the browser's Home button if necessary. Select the **KOV Manufacturer** website tile in the native grid. Use the computer’s normal NETdir pagination if the tile is on another page. The address should change to `NETdir://kov.manufacturer`. A status log with `2/2 products resolved` is expected with both supplied fixtures and no record collisions.
3. Open **Overview → Playtest settings**, select **Enable development transactions**, then **Confirm live effects**. The build, current save session, player state and registered KOV journal entry must all pass the gate. If it refuses to arm, collect the logs before testing payment. **Disable real effects** disarms it. Loading a save or restarting requires another opt-in.

## Purchase, delivery, SMS and collection

1. Under **Catalogue**, open **Vitality Development → Vitality Sample**. Leave the tier at 5. Select **Review order**, check the total against the displayed balance, then select **Confirm purchase**. Expect exactly **120 eddies** removed and one new order. Rapid repeat input on that confirmation should have no second effect. An unaffordable quote should show insufficient funds and offer no confirmation. The checkout service rechecks the current balance independently.
2. Open **Order history**. Expect **In transit**, then **Ready to collect** after one game minute. Close the computer and let game time advance, or use in-game Skip Time. Open the phone's messages. Expect **KOV Manufacturer → Order deliveries** with a delivery-ready SMS. Open the message to mark it read.
3. Return to the website and select **Collect** on the ready order. Expect one Health Booster and **Collected**. Refresh and verify that repeat input cannot grant another item.
4. Repeat with **Recovery Development → Recovery Sample**, priced at **90 eddies** and backed by `Items.FirstAidWhiffV0`. After a second delivery interval, expect a fresh notification from the same KOV contact and two distinct entries in NETdir order history. The SMS thread reuses the same journal message, so it is not a per-order transcript. Collect once and verify the corresponding item.
5. Save, restart and verify the two orders and counts persist. Load another character and the original pre-purchase save, then return to the purchased save. The two orders should be absent from the other saves and present once in the purchasing save. Reloading a saved notification claim should not repeat that SMS. Also check a vanilla NETdir site and use **Return to NETdir**.
6. If an order enters **Recovery required**, record eddies, item quantities and the matching order ID. Preserve that save. Do not retry the effect on that order. Core quarantines ambiguous effects without automatically applying a compensating charge or grant.

## Diagnostics

Use the latest `red4ext/logs/kov-*.log`, REDscript's `r6/logs/redscript_rCURRENT.log`, and ArchiveXL's log under `red4ext/logs`. For each order check `payment_intent`, `payment_balance_before`, `payment_balance_after`, `payment_result`, `delivery_dispatched`, `delivery_ready`, `sms_requested`, `collection_intent`, `collection_quantity_before`, `collection_quantity_after`, and `collection_result`. A second-delivery `sms_requested` with detail 2 means Core requested reset and reactivation. It does not by itself prove a second phone notification appeared. A transaction result of 1 means the native return and observed delta agreed, -1 means Core stopped before the effect, and 0 means uncertain. `KOV_RECOVERY_REQUIRED` identifies an order that cannot be replayed automatically.

## NETdir access patch

Apply the script-only patch over the storefront playtest build while the game is closed. Open Net, use **Home** once, then select **Open KOV Manufacturer** at the top-right of that home page. The shortcut opens the same storefront directly and does not rely on any grid slot. No need to search subsequent pages.

The KOV log reports browser initialization, lookup of the contact from the shared cooked journal, activation state for the site and page, whether the main-page link resolves, and the site's one-based position in the active directory. Zero position means it was absent or filtered. The icon diagnostic checks the reference and part name, not whether the game drew the image. A valid directory position can still be omitted by a grid override. The Browser Extension Framework research shows that its additional journal sites depend on its settings and on main-page resolution. Zenitex Core's inspected descriptor provides localization and does not supply a website-registration mechanism. Neither is required.

If the shortcut is missing or fails, capture the latest KOV and ArchiveXL logs after opening Home once. `netdir_home_shortcut_ready`, `netdir_shortcut_clicked` and `netdir_storefront_opened` identify where the access path got to. The packaged KOV archive and resources are unchanged by this patch.

## NETdir regression patch

The supplied runtime log records the contact and compiled browser hook, missing direct website lookups, and shortcut construction without a click. This patch restores the direct interactive text leaf used by the earlier working shortcut. Storefront controls also bind input to their text leaves. The shortcut intentionally remains visible on Home while the native directory path is being verified.

Registration now checks the game journal's website and page lists across all states using the KOV site ID and route, then activates discoveries by their actual journal hashes. `netdir_vanilla_site` records the runtime parent chains of AutoFixer and EZEstates when those entries are present. `netdir_journal_not_found_after_scan` distinguishes a missing database entry from a failed hardcoded lookup. The archive remains unchanged because the logs establish failed lookups, and do not establish which authored resource change would repair registration. Cooked vanilla journal data and the oversized OnlyGonks ZIP were unavailable for offline inspection.

Open Home once and click **Open KOV Manufacturer**. Look for `netdir_shortcut_release`, `netdir_shortcut_clicked`, and `netdir_storefront_opened`. Native grid placement and runtime input remain to be verified. No installed mod is identified as the cause by the supplied logs.

### OnlyGonks reference follow-up

The supplied standalone script attaches its own listener in `BrowserGameController.OnInitialize` and removes it on uninitialization. The listener derives from Browser Extension Framework's `BrowserEventsListener`, sets the site address and icon in the framework's site data, and returns Ink widgets for a requested URL. That code does not establish a vanilla journal registration path. Its widget code provides no evidence that switching KOV's handling to `OnClick` would work independently of the reference's dependencies.

KOV now looks for a vacant, hidden pair of native Home image and text widgets under visible parents. It uses vanilla `WebPage.SetSlot` and the existing LinkControllers, leaving occupied slots and pagination alone. An existing visible KOV route takes precedence. If the grid has no eligible slot, use the direct text shortcut. Neither path requires the native KOV journal entry. `netdir_home_native_slot` reports its one-based position, or zero when no slot is available. `netdir_kov_route_requested` identifies input that reached the browser route. Check the first Home view only. In-game placement and input remain unverified.
