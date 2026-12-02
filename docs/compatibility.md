# Compatibility

The runtime target is Cyberpunk 2077 2.50 on Windows x64 with RED4ext 1.31.x and REDscript 0.5.32 or a compatible version. The native SDK is pinned in CMake. Confirm runtime compatibility on the actual game build before release. Phantom Liberty is optional for Core. Series requiring additional content must declare it and remain unavailable until Core can verify that requirement.

Linux builds the portable catalogue and its tests. The compiler smoke check needs a vanilla script bundle matching the game version being validated. The bundled research reference is useful for semantic checking and requires independent version provenance for a 2.50 compatibility claim.

Core has no runtime dependency on research checkouts or external services. Series can own additional dependencies. The capability contract currently rejects unsupported series requirements and marks products with unsupported requirements unavailable.
