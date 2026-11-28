# Both real compilers must succeed before packaging.
# Reference bundle is read from the existing research repository, never packaged.
param([string] $BaselinePath = "")
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$root = Join-Path ([System.IO.Path]::GetTempPath()) ("kov-ci-" + [guid]::NewGuid().ToString("N"))
$source = (Resolve-Path (Join-Path $PSScriptRoot '../r6/scripts')).Path
$referenceCommit = 'cef7bcdde6143ed788cc5d5fe3e5cd35a29c4069'
$referenceBlob = 'b49c624f00acbe1a4f952db1b37151aaeacd58e4'

function Download-Verified([string] $Url, [string] $Destination, [string] $Sha256) {
    Invoke-WebRequest -Uri $Url -OutFile $Destination
    if ((Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash.ToLowerInvariant() -ne $Sha256) {
        throw "Compiler download failed checksum verification: $Destination"
    }
}
function Assert-Exit([string] $Label) {
    if ($LASTEXITCODE -ne 0) { throw "$Label failed (exit $LASTEXITCODE)" }
}
function Assert-Output([string] $Path) {
    if (!(Test-Path -LiteralPath $Path -PathType Leaf) -or (Get-Item -LiteralPath $Path).Length -lt 1000000) {
        throw "Compiler did not produce a complete output bundle: $Path"
    }
}
New-Item -ItemType Directory -Path $root | Out-Null
try {
    $r6 = Join-Path $root 'r6'
    $cache = Join-Path $r6 'cache'
    $scripts = Join-Path $r6 'scripts'
    $logs = Join-Path $r6 'logs'
    New-Item -ItemType Directory -Force -Path $cache,$scripts,$logs | Out-Null
    Copy-Item -LiteralPath (Join-Path $source 'KOV') -Destination $scripts -Recurse
    $baseline = Join-Path $cache 'final.redscripts'
    if ($BaselinePath) {
        Copy-Item -LiteralPath $BaselinePath -Destination $baseline
    } else {
        $url = "https://raw.githubusercontent.com/m1nsook/MURDERBUX/$referenceCommit/learning/r6/cache/final.redscripts"
        Invoke-WebRequest -Uri $url -OutFile $baseline
    }
    # Git blob hash pins both size and contents; no Git repository or LFS needed.
    $actual = (& git hash-object --no-filters -- $baseline)
    Assert-Exit 'Baseline hash'
    if ($actual.Trim() -ne $referenceBlob -or (Get-Item $baseline).Length -ne 19280419) {
        throw 'Game baseline does not match the pinned MURDERBUX reference'
    }
    Write-Host "Verified reference script bundle: $referenceBlob"

    # Standalone compiler used for semantic CI (same release as M1 Arc).
    $cli = Join-Path $root 'redscript-cli.exe'
    Download-Verified 'https://github.com/jac3km4/redscript/releases/download/v1.0.1/redscript-cli.exe' $cli '5e6dfcc914a41e300dac15cef245a84e5f881e1e3225265ebebb732e684a1717'
    & $cli format -s $scripts
    Assert-Exit 'REDscript syntax'
    & $cli lint -s $scripts -b $baseline
    Assert-Exit 'REDscript strict semantic lint'
    $compiled = Join-Path $root 'ci-compiled.redscripts'
    & $cli compile -s $scripts -b $baseline -o $compiled
    Assert-Exit 'REDscript CI compile'
    Assert-Output $compiled

    # The actual 0.5.32 runtime SCC command-line entry point used by RED4ext.
    # Use a private temporary game-layout copy; never modify the real game.
    $zip = Join-Path $root 'runtime.zip'
    Download-Verified 'https://github.com/jac3km4/redscript/releases/download/v0.5.32/redscript-v0.5.32-windows.zip' $zip '882c57a80b07e453bc8a34cd8430f460aceed789581de8743638e19dcfb7936f'
    $runtime = Join-Path $root 'runtime'
    Expand-Archive -LiteralPath $zip -DestinationPath $runtime
    $scc = @(Get-ChildItem -LiteralPath $runtime -Filter 'scc.exe' -Recurse -File)
    if ($scc.Count -ne 1 -or !(Test-Path (Join-Path $scc[0].DirectoryName 'scc_lib.dll'))) {
        throw 'Runtime release does not contain the expected SCC CLI and library'
    }
    $runtimeOut = Join-Path $cache 'final.redscripts.modded'
    $arguments = @('-compile', ('"' + $scripts + '"'), ('"' + $baseline + '"'), '-outputCacheFile', ('"' + $runtimeOut + '"'), '-Wnone', '-threads', '4')
    $stdout = Join-Path $root 'scc.stdout.log'
    $stderr = Join-Path $root 'scc.stderr.log'
    $process = Start-Process -FilePath $scc[0].FullName -ArgumentList $arguments -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    # Runtime SCC may show an error dialog; fail rather than hang unattended.
    $timedOut = !$process.WaitForExit(180000)
    if ($timedOut) { $process.Kill(); $process.WaitForExit() }
    foreach ($file in @($stdout,$stderr) + @(Get-ChildItem -LiteralPath $logs -Filter '*.log' -File | ForEach-Object FullName)) {
        if (Test-Path -LiteralPath $file) { Get-Content -LiteralPath $file }
    }
    if ($timedOut) { throw 'Runtime SCC timed out (possibly a compiler error dialog)' }
    if ($process.ExitCode -ne 0) { throw "Runtime SCC failed: $($process.ExitCode)" }
    Assert-Output $runtimeOut
    Write-Host 'Both standalone and runtime REDscript compilers passed.'
    if ($env:GITHUB_STEP_SUMMARY) {
        Add-Content $env:GITHUB_STEP_SUMMARY "### Compiler validation"
        Add-Content $env:GITHUB_STEP_SUMMARY "- REDscript CLI v1.0.1: strict lint and compile passed."
        Add-Content $env:GITHUB_STEP_SUMMARY "- Runtime SCC v0.5.32: compile passed."
        Add-Content $env:GITHUB_STEP_SUMMARY "- Reference and compiler artifacts verified; generated game bundles are not published."
    }
} finally {
    Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
}
