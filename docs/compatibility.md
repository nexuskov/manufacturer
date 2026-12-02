# Compatibility

The runtime target is Cyberpunk 2077 2.50 on Windows x64 with RED4ext 1.31.x and REDscript 0.5.32 or a compatible version. The native SDK is pinned in CMake. Confirm runtime compatibility on the actual game build before release. Phantom Liberty is optional for Core. Series requiring additional content must declare it and remain unavailable until Core can verify that requirement.

Linux builds the portable catalogue and its tests. The compiler smoke check needs a vanilla script bundle matching the game version being validated. The bundled research reference is useful for semantic checking and requires independent version provenance for a 2.50 compatibility claim.

Core has no runtime dependency on research checkouts or external services. Series can own additional dependencies. The capability contract currently rejects unsupported series requirements and marks products with unsupported requirements unavailable.

## Cyberpunk 2.50 script-bundle prerequisite

The reference bundle passes strict semantic compilation, but its Git history does not identify a game version or record how the file was obtained. Its SHA-256 is `b78043064ae90fb80861b0d885d1c8dbcd22070f1db71f20664d19f2d83c4aac`.

To establish provenance, obtain the stock `r6/cache/final.redscripts` from a clean, storefront-verified Cyberpunk 2077 installation that reports version **2.50**. Record the version and distribution and hash the stock file before launching with mods. On Windows, from the game root, use `Get-FileHash -Algorithm SHA256 .\r6\cache\final.redscripts`. A matching hash confirms byte identity with the reference for that installation. If it differs, use the verified stock bundle privately and rerun strict lint and compilation with it. Record its hash and the result. The game smoke test separately verifies mod loading and persistence on the target installation. Keep the bundle out of Git and ZIPs.
