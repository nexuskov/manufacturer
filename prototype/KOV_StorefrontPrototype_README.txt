KOV Manufacturer Storefront Prototype
Native Ink for Cyberpunk 2077 NETdir

Installation

1. Close Cyberpunk 2077. Install REDscript 0.5.32 with a compatible game
   installation.
2. Extract this ZIP into the Cyberpunk 2077 installation folder. When
   updating the previous prototype or viewport patch, overwrite matching
   files. The ZIP is a full install and includes the placeholder artwork.
3. On an in-game computer, open the NETdir directory (ncity.pub) and
   select KOV Storefront Preview. On vanilla NETdir the launcher is in
   the upper right. With optional Browser Extension Framework enabled,
   look for a directory tile, which may be on another page.
   The address reads NETdir://kov.storefront-preview.

The only required mod is REDscript. The preview session starts with a
simulated balance and an empty delivery list. It works independently of
KOV Core and uses the existing 12 demo products.

In-game acceptance

- Test on a 16:9 screen, a 4:3 or 5:4 screen and an ultrawide screen.
  Reopen the preview after changing the display mode so it measures the
  new NETdir content viewport.
- Scroll the All Cyberware catalogue with the mouse wheel over a product
  and in the gaps. Verify you can reach the last card and return to the
  first. Check that the pointer still highlights cards and controls.
- Open a product from a scrolled position and go Back. Switch to a
  series, then return to All Cyberware and check the prior scroll offset.
  Select the active tab or Deliveries twice and verify it does not jump.
- Select different delivery methods, verify the total and review the
  order. Back should retain the selected method. Place the order, verify
  the simulated debit and follow the existing Skip 1 Hour and Collect
  flow. Repeat with multiple deliveries to check the list scroll.
- Use the storefront NETdir button and the game's Home button. Check
  that the ordinary directory returns and that a new visit starts one
  clean preview session.

Uninstallation

Close the game. Remove r6/scripts/KOV_StorefrontPrototype/ and
archive/pc/mod/KOV_StorefrontPrototype.archive. The two prototype text
files in the game root can also be removed.

See KOV_StorefrontPrototype_VALIDATION.txt for compiler results and scope.
