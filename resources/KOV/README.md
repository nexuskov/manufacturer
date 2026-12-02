# KOV WolvenKit project

Open `KOV.cpmodproj` in WolvenKit 9.1.1. The cooked CR2W files are in `source/archive/kov`, the editable JSON exports are in `source/raw/kov`, and the ArchiveXL descriptor is in `source/resources/archive/pc/mod`. The assets contain original KOV identifiers and text. No game files or third-party assets are included.

## Rebuild with WolvenKit CLI

Use WolvenKit CLI 9.1.1 and .NET 10. Run from the repository root. In PowerShell, set `$wkit` to the full executable path.

```powershell
$stage = Join-Path ([System.IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
New-Item -ItemType Directory -Force "$stage/KOV/kov", "$stage/out", "$stage/check" | Out-Null
& $wkit convert deserialize resources/KOV/source/raw/kov -o "$stage/KOV/kov"
if ($LASTEXITCODE -ne 0) { throw "CR2W conversion failed" }
& $wkit pack "$stage/KOV" -o "$stage/out"
if ($LASTEXITCODE -ne 0) { throw "Archive packing failed" }
& $wkit extract "$stage/out/KOV.archive" -o "$stage/check"
if ($LASTEXITCODE -ne 0) { throw "Archive extraction failed" }
Get-ChildItem "$stage/check" -Recurse -File
```

The extracted archive must contain only `kov/manufacturer.journal` and `kov/manufacturer.json`. Inspect the journal contact, conversation and localized message, then copy the verified `KOV.archive` to `resources/KOV/cooked/KOV.archive` and the two CR2W files to `resources/KOV/source/archive/kov`. Core packages the archive and `KOV.archive.xl` side by side under `archive/pc/mod`. The target installation needs ArchiveXL and its supported prerequisites. WolvenKit is a development tool.

ArchiveXL registers the contact and its language resources. The single reusable `ready` message points to NETdir history, which remains the per-order record. Each order claims its SMS attempt before activating the journal message. If activation cannot be confirmed after the claim, Core logs the ambiguity and keeps the order visible in NETdir without retrying that SMS. This bounds SMS assets independently of order count and favors avoiding duplicate pushes over guaranteeing an SMS after an interruption.
