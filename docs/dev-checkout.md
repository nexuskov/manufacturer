# Development checkout playtest

The optional CET interface drives the native Core quote engine and the existing save-bound KOVOrderStore. It supplies simulated currency and inventory effects. Core handles quotation, single use, order insertion, transition validation, game-time scheduling, collection and recovery. No real player funds or inventory operations are enabled.

## Install

1. Download **KOV-Core-windows-x64** and **KOV-Development-Checkout** from the same GitHub Actions run. Each Actions download contains an inner game-root ZIP.
2. With the game closed, extract the inner Core ZIP and then the inner development ZIP into the Cyberpunk 2077 folder containing `bin`, `r6`, and `red4ext`. The current Core package must overwrite the earlier Core files. Do not apply the earlier persistence TEST or RESTORE overlays over this build.
3. Install RED4ext, REDscript and a game-compatible Cyber Engine Tweaks build. CET is required by the development UI only. Use disposable saves. Open the configured CET overlay and find **KOV Development Checkout**.
4. The overlay should show 500 test credits and **Vitality Sample**. Core discovers the sample through its manifest, so the fixture requires no Core rebuild or changes to register a different series.

## Functional test

1. Make a manual save on a disposable character A. Note real eddies and inventory. Quote **Vitality Sample**, then confirm once. Expect 380 test credits, exactly one new Core order, and **In transit**. Reopening the UI must not repeat checkout.
2. Close the overlay and allow one game minute to pass. Use the game's Skip Time menu where available. Open the overlay and collect the **Ready** test parcel. Expect **Collected** and no further collection button. Verify eddies and inventory are unchanged.
3. Save A again and restart the game. Load A's post-purchase save and verify the collected Core order and 380 credits. Load character B and A's older pre-purchase save and verify the new order is absent from both. Return to A's post-purchase save and verify it is present exactly once. If a save started with the old seeded order, use the change in count and the visible test-order label to distinguish the two. Older seeded orders remain readable and are not actionable in the simulation lane.
4. On another disposable save, switch **Next charge: normal** to **Next charge: unknown result** and place one sandbox order. Expect **Recovery required**, no collection button and `KOV_RECOVERY_REQUIRED uncertain effect for order <id>` in the KOV log. The uncertain amount remains reserved. Save and restart and verify the order stays quarantined without repeating the effect.
5. Find Core logs under `red4ext/logs/kov-*.log` and script errors under `r6/logs/redscript_rCURRENT.log`. Record the game build, counts, states and whether real eddies and inventory changed.

## Uninstall

Exit the game, remove the three paths below, and retain Core. Discard disposable playtest saves or return to their pre-install versions.

- `red4ext/plugins/KOV/series/kov.dev-checkout.json`
- `r6/scripts/KOVDevCheckout/Checkout.reds`
- `bin/x64/plugins/cyber_engine_tweaks/mods/KOVDevCheckout/init.lua`
