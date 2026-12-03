# Compiler validation

The Windows x64 workflow builds KOV.dll with MSVC, CMake and the pinned RED4ext SDK. It runs the existing CTest suite, strict REDscript CLI 1.0.1 lint and semantic compilation, and the shipped Windows SCC 0.5.32 with its matching library. The strict CLI uses its default fatal diagnostic level. SCC runs separately against the same stock reference in an isolated game layout.

## CI baseline access

The workflow checks out only `learning/r6/cache/final.redscripts` from private `m1nsook/MURDERBUX` at commit `cef7bcdde6143ed788cc5d5fe3e5cd35a29c4069`. Set the `KOV_REFERENCE_TOKEN` Actions repository secret on `nexuskov/manufacturer` to a credential with **Contents: read** access to that reference repository. GitHub's automatic token is scoped to the current repository. Both upstream executable downloads and the reference bundle must match their pinned SHA-256 values.

GitHub withholds repository secrets from fork and Dependabot pull requests. Those runs fail the baseline access step. To validate a reviewed fork contribution, use a trusted branch in the Core repository. The workflow never publishes the private reference, generated script caches, or credentials.

## Triggers and packaging

The existing workflow runs once for relevant pull-request changes, a manual dispatch, or a `kov-playtest-*` tag. Pull requests validate the build without publishing ZIPs. A normal manual run publishes the production game-root ZIP. A playtest tag uses the development build and includes the two acceptance series. Both ZIP types are checked before upload, then downloaded and verified against the build inputs.

Historical storefront and patch tags retain their original workflows at their tagged commits. Use the complete playtest package for new testing from main.

On Windows, run `pwsh -File tools/check-redscript.ps1 -BaselinePath C:\path\to\final.redscripts` with the pinned reference and Python on PATH. To validate a different game bundle locally, use the [portable semantic check](testing.md). The reference's exact game-version provenance is tracked in [compatibility](compatibility.md). SCC confirms script compilation, while live RTTI binding and gameplay require an installed game.
