KOV Manufacturer Storefront Prototype — Viewport 3
Native Ink for Cyberpunk 2077 NETdir

Installation

1. Close Cyberpunk 2077. Install REDscript 0.5.32 for your game installation.
2. Extract this ZIP directly into the Cyberpunk 2077 installation folder.
   The ZIP uses these two install locations.
     r6/scripts/KOV_StorefrontPrototype/
     archive/pc/mod/KOV_StorefrontPrototype.archive
3. Open an in-game computer and go to the NETdir directory (ncity.pub).
   Open KOV Storefront Preview. On vanilla NETdir the launcher is in the
   upper-right of the page content. With the optional Browser Extension
   Framework enabled it is a directory tile and may appear on another page.
   The browser address reads NETdir://kov.storefront-preview.

Use the mouse wheel over the catalogue or delivery list to scroll when
the list overflows. The original content scale is preserved. The shell
uses available NETdir width up to 2048 design units, and its height is
1000 units. Reopen the preview after a display-mode change.

The storefront starts with a simulated balance and empty deliveries. Choose
any product, select a delivery option, review the total and place a test
order. Use SKIP 1 HOUR in Deliveries until the order is ready. COLLECT opens
a confirmation screen. The NETdir button returns to the directory and
clears the preview session. The next visit starts with fresh demo data.

Dependencies

REDscript 0.5.32 and the native Cyberpunk 2077 resources. Browser Extension
Framework is optional. Its listener publishes the directory tile when
available and enabled. The native browser hook owns the page in either
case. REDscript is the sole mod dependency for the standalone launch path.

Uninstallation

Close the game and delete the prototype script folder and archive.
  r6/scripts/KOV_StorefrontPrototype/
  archive/pc/mod/KOV_StorefrontPrototype.archive
Remove these two KOV_StorefrontPrototype text files if you extracted them
into the game folder. Keep your existing KOV Manufacturer installation.

See KOV_StorefrontPrototype_VALIDATION.txt for compiler results and the
checks that require the game or asset exports.
