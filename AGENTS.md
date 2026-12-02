# KOV Manufacturer Core

Keep Core independent of every series. Series supply manifests, records, assets, localization, and gameplay. Develop and validate changes in this checkout. Treat other repositories and game bundles as read-only research references and keep them out of Core packages.

Follow the phase order in [the roadmap](docs/roadmap.md) and update [development status](docs/development-status.md) with actual verification. See [testing](docs/testing.md) for native, semantic, and game checks. Verify engine API signatures and lifecycle behavior before adding hooks or persistence.

## Mandatory integration constraints

- Production and development use native RED4ext and REDscript. Do not add Cyber Engine Tweaks, Lua, temporary checkout overlays, or a parallel commerce, order or delivery implementation.
- Virtual Atelier, Virtual Atelier Delivery and Browser Extension Framework are research references only. Core must load and operate independently of all three.
- Future series register declaratively with existing Core builds. Keep product identities, content, and assets outside the manufacturer implementation.
- Keep currency and inventory mutations behind the verified safety gate. Preserve ambiguous outcomes for recovery. Consolidate manual verification into a single end-to-end game playtest.
- Keep fixtures out of production packages. Downloadable builds are single game-root ZIP files.

ArchiveXL is permitted for journal registration, localization and custom resources. Use WolvenKit or WolvenKit CLI to author and cook KOV-owned resources. Keep commerce and delivery in Core.
