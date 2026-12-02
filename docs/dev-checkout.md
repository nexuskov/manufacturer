# Development checkout playtest

This optional Cyberpunk overlay gives a disposable save 500 test credits. Buy and collect a test parcel through the KOV catalogue. Purchases, delivery deadlines and collected parcel receipts are stored in that save. The overlay has no real eddy or inventory operations. It uses a development ledger separate from the Core order store and does not change Core files.

## Install

1. Use a disposable save and a Core build containing the manifest v1 catalogue and the restored order store, such as commit `0967ad4` from [Windows build 46792735348](https://github.com/nexuskov/manufacturer/actions/runs/46792735348). Leave the persistence TEST overlay removed.
2. Install a game-compatible Cyber Engine Tweaks build if it is missing. CET is used by this development UI. The Core DLL and its production package have no CET dependency.
3. Exit the game. Extract the development-checkout ZIP into the game root containing `bin`, `r6`, and `red4ext`. The archive contains only three additive files listed below. No build, patch, or source editing is required.
4. Launch and load a disposable save. Open the CET overlay using your configured CET overlay key. Look for **KOV Development Checkout**. The first launch should show **500 test credits**, **Vitality Sample**, and **0 orders** in an empty save.

## Play and verify save isolation

1. On character A, make a manual pre-purchase save. Note real eddies and inventory. In the overlay, choose **Quote Vitality Sample** and **Confirm sandbox purchase**. Expect 380 test credits, one **In transit** parcel, and no active confirmation until a new quote is requested.
2. Close the overlay and allow at least one in-game minute to pass. Use the game's Skip Time menu where available. Open the overlay and expect **Ready**. Choose **Collect test parcel**. A subsequent frame should show **Collected** with no collection button. Verify real eddies and inventory did not change.
3. Save A again. Exit the game and restart. Load A's post-purchase save and expect 380 credits and one collected receipt. Load character B and A's older pre-purchase save and expect 500 credits and zero receipts in each. Return to A's post-purchase save and expect 380 credits and one collected receipt again.
4. Verify Core order isolation in the same session if you still have the original seeded Core save. With the original RESTORE script installed, load B and A's pre-seed save, each expecting `KOV order store ready: 0 orders`. Return to A's seeded Core save, expecting `KOV order store ready: 1 orders`. The developer overlay receipt count is separate from the KOV order-store log.
5. For a funds check, make four purchases on a disposable save and request a fifth quote for the same product. The price remains 120 and the balance is 20. The overlay should show **Insufficient test credits**.

Core logs are under `red4ext/logs/kov-*.log`. The sample must resolve in Core before it appears in the overlay. For missing scripts check `r6/logs/redscript_rCURRENT.log`. If a Core log reports an item-record collision, use a test installation without the competing series. Game load, CET UI and save isolation require this playtest even when offline checks pass.

## Uninstall

Exit Cyberpunk. Remove these files from the game root and keep the original Core files. Discard disposable saves made with the overlay or keep their pre-install versions.

- `red4ext/plugins/KOV/series/kov.dev-checkout.json`
- `r6/scripts/KOVDevCheckout/Checkout.reds`
- `bin/x64/plugins/cyber_engine_tweaks/mods/KOVDevCheckout/init.lua`
