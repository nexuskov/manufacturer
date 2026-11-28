# Compiler validation

Native C++ is compiled against the pinned RED4ext SDK with MSVC x64 and CMake. RED4ext itself is the plugin loader, not a separate C++ compiler. Its runtime REDscript compiler entry point is SCC.

CI also runs:
- REDscript CLI v1.0.1: syntax parsing, strict semantic lint and compilation.
- REDscript runtime SCC v0.5.32: the same command-line compiler interface invoked by RED4ext, with a temporary r6 directory and separate output.

Both official upstream binary downloads are SHA-256 pinned. The existing MURDERBUX game bundle is pinned by commit, Git blob hash and size; no new copy is stored in this repository or uploaded as an artifact. If the reference becomes unavailable, CI fails rather than silently skipping semantic checks. The same baseline can be supplied locally via `pwsh -File tools/check-redscript.ps1 -BaselinePath C:\path\to\final.redscripts`.

The workflow packages the KOV DLL and source scripts only after native tests and both compiler passes. Documentation-only changes do not trigger builds. SCC cannot load KOV.dll outside the game, so native RTTI binding and gameplay still need an in-game check.
