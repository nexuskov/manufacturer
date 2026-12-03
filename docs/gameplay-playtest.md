# KOV Manufacturer development acceptance

This build enables real Cyberpunk eddy and inventory operations only after an explicit opt-in in the current game session. Use disposable saves. The development DLL and two test manifests are for this playtest. Ordinary Core builds compile without the development capability and package neither manifest.

## Install

1. Close Cyberpunk. Install compatible RED4ext, REDscript and ArchiveXL, including their required dependencies. The KOV build does not use CET or a browser framework.
2. Remove these retired KOV development files if present: `r6/scripts/KOVDevCheckout/Checkout.reds`, `red4ext/plugins/KOV/series/kov.dev-checkout.json`, and `bin/x64/plugins/cyber_engine_tweaks/mods/KOVDevCheckout/init.lua`. This avoids a stale script or a duplicate record. Leave older KOV TEST or RESTORE overlays uninstalled.
3. Extract the single GitHub Actions ZIP directly into the game directory containing `bin`, `r6`, and `red4ext`. It installs the matching DLL and scripts, both ArchiveXL files under `archive/pc/mod`, and two independent series manifests. Use the complete build for the integrated storefront because it adds native catalogue calls.

## Find the website and enable effects

1. Load a disposable character with at least 210 eddies. Make a manual save before buying. Record the starting balance and quantities of Health Booster and the Bounce Back item.
2. Use the computer in V's **Megabuilding H10 apartment**, open **Net**, and select **KOV Manufacturer** on the left of the first NETdir directory view. The address should change to `NETdir://kov.manufacturer`. A status log with `2/2 products resolved` is expected with both supplied fixtures and no record collisions.
3. Open **Playtest settings** in the storefront header, select **Enable development transactions**, then **Confirm live effects**. The build, current save session, player state and registered KOV journal entry must all pass the gate. If it refuses to arm, collect the logs before testing payment. **Disable real effects** disarms it. Loading a save or restarting requires another opt-in.

## Purchase, delivery, SMS and collection

1. In the series rail, open **Vitality Development**, then **Vitality Sample**. Leave **Legendary** selected. Select **Review order**, check the total against the displayed balance, then select **Confirm purchase**. Expect exactly **120 eddies** removed and one new order. Rapid repeat input on that confirmation should have no second effect. An unaffordable quote should show insufficient funds and offer no confirmation. The checkout service rechecks the current balance independently.
2. Open **Deliveries**. Expect **In transit**, then **Ready to collect** after one game minute. Close the computer and let game time advance, or use in-game Skip Time. Open the phone's messages. Expect **KOV Manufacturer → Order deliveries** with a delivery-ready SMS. Open the message to mark it read.
3. Return to the website and select **Collect** on the ready order. Expect one Health Booster and **Collected**. Refresh and verify that repeat input cannot grant another item.
4. Repeat with **Recovery Development → Recovery Sample**, priced at **90 eddies** and backed by `Items.FirstAidWhiffV0`. After a second delivery interval, expect a fresh notification from the same KOV contact and two distinct entries in NETdir order history. The SMS thread reuses the same journal message, so it is not a per-order transcript. Collect once and verify the corresponding item.
5. Save, restart and verify the two orders and counts persist. Load another character and the original pre-purchase save, then return to the purchased save. The two orders should be absent from the other saves and present once in the purchasing save. Reloading a saved notification claim should not repeat that SMS. Also check a vanilla NETdir site and use **NETdir**.
6. If an order enters **Recovery required**, record eddies, item quantities and the matching order ID. Preserve that save. Do not retry the effect on that order. Core quarantines ambiguous effects without automatically applying a compensating charge or grant.

## Diagnostics

Use the latest `red4ext/logs/kov-*.log`, REDscript's `r6/logs/redscript_rCURRENT.log`, and ArchiveXL's log under `red4ext/logs`. For each order check `payment_intent`, `payment_balance_before`, `payment_balance_after`, `payment_result`, `delivery_dispatched`, `delivery_ready`, `sms_requested`, `collection_intent`, `collection_quantity_before`, `collection_quantity_after`, and `collection_result`. A second-delivery `sms_requested` with detail 2 means Core requested reset and reactivation. It does not by itself prove a second phone notification appeared. A transaction result of 1 means the native return and observed delta agreed, -1 means Core stopped before the effect, and 0 means uncertain. `KOV_RECOVERY_REQUIRED` identifies an order that cannot be replayed automatically.

## Default Net-tab integration

Open **Net** on V’s apartment computer. On the first NETdir directory view, **KOV Manufacturer** has a dedicated tile on the left. Click its icon or name to enter the storefront. Normal sites retain their original link widgets and pagination. If the KOV tile is missing, stop at the first page and capture the latest KOV log.

Vanilla `ShowInternet` calls `SetDefaultPage`; it does not wait for a separate Home action. KOV registers during `BrowserController.Init` before the default-page request. The tile mounts before the vanilla page-spawn callback fills the directory. It has its own layout space and access does not depend on ArchiveXL website enumeration. ArchiveXL remains in use for the KOV contact and SMS assets. Native journal inclusion of the KOV website is unconfirmed.

Expected log sequence is `netdir_kov_registered`, `netdir_tab_default:NETdir://ncity.pub`, `netdir_kov_tile_mounted_on_initial_directory`, then `netdir_kov_tile_click` and `netdir_storefront_opened` after clicking. The supported REDscript compiler checks the hooks. Initial display, layout and click behavior require in-game confirmation.

### Directory and storefront layout patch

Keep commit `e87c83b` as the in-game access baseline. The tester confirmed its tile opened KOV and displayed both development products. Its reserved column changed the stock directory layout. This patch contributes KOV to the installed Browser Extension Framework grid through conditional script integration only when that module is already installed. The host renderer handles placement and pagination, and KOV skips the reserved column after detecting its route on the rendered grid. Standalone installs retain the verified entry when the vanilla directory lacks a KOV slot. They do not require the framework.

After applying both scripts, open **Net** once. Check that the existing paginated directory stays at its original size and that KOV appears as a regular tile. Click the KOV artwork or label. Inside KOV, check that both cards have aligned **View details** controls, then move the pointer across the center and edges of a tab or button. The button should highlight and take input over its visible face. The patch sets an inset on the page panel, anchors card controls to a shared baseline, and gives buttons a rectangular pointer target matching their visual bounds. Collect the latest KOV log if the native placement path falls back: `netdir_kov_in_native_grid` and `netdir_kov_standalone_entry` identify the selected path.

### Button and directory polish

The previous layout playtest confirmed the integrated KOV slot, pagination, and opening both products. The opaque white buttons came from the topmost white pointer layer despite its low HDR tint alpha. The revised shared button uses its dark visual base for hit testing, keeps the label on top, and uses explicit hover, press, selection and disabled colors.

The grid provider claims the browser session while enabled, even on pages that don't display KOV. KOV removes the standalone tile and restores any margin or scale it applied when grid ownership succeeds. The frame wraps the native slot artwork with the already shipped AutoFixer frame and masks the center with the KOV icon. The artwork overlay is decorative and only attaches to a canvas so it cannot change flow layout. On page reuse it is removed with its slot. Other slot container types retain their existing icon. Recheck frame alignment, click-through and duplicate suppression in-game.

### Commerce arming patch

With the game closed, apply the three-file patch over the working storefront. Open KOV and arm once in **Overview → Playtest settings**. If it arms, continue the existing purchase-to-collection procedure on the same disposable save. If it refuses, read the newest `red4ext/logs/kov-*.log` for `development_arm_rejected:<reason>`. A missing journal reason includes the precise class and path. `restricted_scene_tier` reports the tier as `detail`. The checkout operation also reports its own preflight rejection if state changes after arming. No layout or frame test is required for this patch.
