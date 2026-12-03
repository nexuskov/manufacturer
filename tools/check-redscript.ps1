param(
    [Parameter(Mandatory)]
    [string] $BaselinePath
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$root = Join-Path ([System.IO.Path]::GetTempPath()) ("kov-ci-" + [guid]::NewGuid().ToString("N"))
$source = Join-Path $PSScriptRoot '../r6/scripts/KOV'
$expectedBaseline = 'b78043064ae90fb80861b0d885d1c8dbcd22070f1db71f20664d19f2d83c4aac'

function Assert-Hash([string] $Path, [string] $Sha256) {
    if ((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ne $Sha256) {
        throw "SHA-256 mismatch: $Path"
    }
}

function Download-Verified([string] $Url, [string] $Destination, [string] $Sha256) {
    Invoke-WebRequest -Uri $Url -OutFile $Destination
    Assert-Hash $Destination $Sha256
}

New-Item -ItemType Directory -Path $root | Out-Null
try {
    $reference = (Resolve-Path -LiteralPath $BaselinePath).Path
    Assert-Hash $reference $expectedBaseline
    Write-Host "Verified reference script bundle: $expectedBaseline"

    # Validate exactly the script tree that will be packaged, using strict CLI defaults.
    $cli = Join-Path $root 'redscript-cli.exe'
    Download-Verified 'https://github.com/jac3km4/redscript/releases/download/v1.0.1/redscript-cli.exe' $cli '5e6dfcc914a41e300dac15cef245a84e5f881e1e3225265ebebb732e684a1717'
    python (Join-Path $PSScriptRoot 'validate_scripts.py') --compiler $cli --bundle $reference
    if ($LASTEXITCODE -ne 0) { throw "Strict REDscript validation failed (exit $LASTEXITCODE)" }

    # SCC may update the input cache or show an error dialog. Give it a private
    # game layout, capture its logs, and terminate it if it cannot exit.
    $zip = Join-Path $root 'runtime.zip'
    Download-Verified 'https://github.com/jac3km4/redscript/releases/download/v0.5.32/redscript-v0.5.32-windows.zip' $zip '882c57a80b07e453bc8a34cd8430f460aceed789581de8743638e19dcfb7936f'
    Expand-Archive -LiteralPath $zip -DestinationPath $root
    $scc = Join-Path $root 'engine/tools/scc.exe'
    if (!(Test-Path -LiteralPath $scc -PathType Leaf) -or
        !(Test-Path -LiteralPath (Join-Path $root 'engine/tools/scc_lib.dll') -PathType Leaf)) {
        throw 'Runtime archive did not contain SCC and scc_lib.dll'
    }

    $cache = Join-Path $root 'r6/cache'
    $scripts = Join-Path $root 'r6/scripts'
    $logs = Join-Path $root 'r6/logs'
    New-Item -ItemType Directory -Path $cache,$scripts,$logs | Out-Null
    Copy-Item -LiteralPath $source -Destination $scripts -Recurse
    $baseline = Join-Path $cache 'final.redscripts'
    Copy-Item -LiteralPath $reference -Destination $baseline
    $runtimeOut = Join-Path $cache 'final.redscripts.modded'
    $stdout = Join-Path $root 'scc.stdout.log'
    $stderr = Join-Path $root 'scc.stderr.log'
    $arguments = @('-compile', ('"' + $scripts + '"'), ('"' + $baseline + '"'),
        '-outputCacheFile', ('"' + $runtimeOut + '"'))
    $process = Start-Process -FilePath $scc -ArgumentList $arguments -WorkingDirectory $root `
        -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    $finished = $process.WaitForExit(180000)
    if (!$finished) { Stop-Process -Id $process.Id -ErrorAction SilentlyContinue }
    $process.WaitForExit()
    $logFiles = @($stdout, $stderr) + @(Get-ChildItem -LiteralPath $logs -Filter '*.log' -File | ForEach-Object FullName)
    foreach ($file in $logFiles) {
        if (Test-Path -LiteralPath $file -PathType Leaf) { Get-Content -LiteralPath $file }
    }
    if (!$finished) { throw 'Runtime SCC timed out (possibly a compiler error dialog)' }
    if ($process.ExitCode -ne 0) { throw "Runtime SCC failed (exit $($process.ExitCode))" }
    if (!(Test-Path -LiteralPath $runtimeOut -PathType Leaf) -or (Get-Item -LiteralPath $runtimeOut).Length -lt 1000000) {
        throw 'Runtime SCC did not produce a complete output bundle'
    }
    if (!(Select-String -LiteralPath $logFiles -SimpleMatch 'Compilation complete' -Quiet) -or
        !(Select-String -LiteralPath $logFiles -SimpleMatch 'Output successfully saved' -Quiet)) {
        throw 'Runtime SCC did not report compilation and output'
    }
    Write-Host 'Strict REDscript CLI 1.0.1 and runtime SCC 0.5.32 validation passed.'
} finally {
    Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
}
