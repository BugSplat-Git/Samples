# Downloads bugsplat.exe, the BugSplat CLI, from the BugSplat-Git/bugsplat-cli GitHub release into
# this folder. It isn't checked in: builds run this first, then upload symbols with the exe or put it
# in an SDK zip. The release publishes a zip, so the pin is the zip's SHA-256. To upgrade, change
# $Version and $Sha256 together; the release has the digest beside the zip
# (bugsplat-cli-x86_64-pc-windows-msvc.zip.sha256). Windows on Arm runs this x64 build.
# Other BugSplat repositories have identical copies of this script: update them together.
$Version = "v0.5.0"
$Sha256 = "de773028de720dc98b47f64b9b3902af6a99f35223d4f2231d1efdbe18eb1d71"

$ErrorActionPreference = "Stop"

$asset = "bugsplat-cli-x86_64-pc-windows-msvc.zip"
$exePath = Join-Path $PSScriptRoot "bugsplat.exe"
# Kept beside the exe, so each build can check the exe against the zip the pin covers
$zipPath = Join-Path $PSScriptRoot $asset

# .NET's SHA256 and ZipFile rather than Get-FileHash and Expand-Archive, which fail to autoload
# when pwsh 7 launches this
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Get-Sha256([IO.Stream] $stream) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { [BitConverter]::ToString($sha.ComputeHash($stream)).Replace("-", "") }
    finally { $sha.Dispose() }
}

function Get-FileSha256($path) {
    $stream = [IO.File]::OpenRead($path)
    try { Get-Sha256 $stream } finally { $stream.Dispose() }
}

# Calls $action with the zip's bugsplat.exe entry
function Use-ExeEntry($path, [scriptblock] $action) {
    $zip = [IO.Compression.ZipFile]::OpenRead($path)
    try {
        $entry = $zip.Entries | Where-Object { $_.FullName -eq "bugsplat.exe" } | Select-Object -First 1
        if (!$entry) { throw "$asset $Version has no bugsplat.exe at its root" }
        & $action $entry
    }
    finally { $zip.Dispose() }
}

# The exe receives the BugSplat client secret, so check it on every build, not only after a
# download: a cached copy that was replaced or corrupted is downloaded again.
function Test-Current {
    if (!(Test-Path $exePath) -or !(Test-Path $zipPath)) { return $false }
    if ((Get-FileSha256 $zipPath) -ne $Sha256) { return $false }
    $expected = Use-ExeEntry $zipPath {
        param($entry)
        $stream = $entry.Open()
        try { Get-Sha256 $stream } finally { $stream.Dispose() }
    }
    (Get-FileSha256 $exePath) -eq $expected
}

# Parallel builds (/m) can run this from several projects at once, so only one process checks and
# downloads at a time
$mutex = New-Object System.Threading.Mutex($false, "Global\BugSplatCliDownload")
try {
    try { [void]$mutex.WaitOne() }
    catch [System.Threading.AbandonedMutexException] { } # a build killed mid-download; we own it now
    if (Test-Current) { exit 0 }

    $url = "https://github.com/BugSplat-Git/bugsplat-cli/releases/download/$Version/$asset"
    Write-Host "Downloading bugsplat-cli $Version from $url"

    # Windows PowerShell 5.1 defaults to TLS 1.0 and renders a progress bar that slows the download badly
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = "SilentlyContinue"

    $tempZip = "$zipPath.download"
    Invoke-WebRequest -Uri $url -OutFile $tempZip -UseBasicParsing

    # The tag could be moved to a different asset, so only accept the zip this script pins
    $actual = Get-FileSha256 $tempZip
    if ($actual -ne $Sha256) {
        Remove-Item -Force $tempZip
        throw "$asset $Version has SHA-256 $actual, expected $Sha256"
    }
    Move-Item -Force $tempZip $zipPath

    $tempExe = "$exePath.download"
    Use-ExeEntry $zipPath { param($entry) [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $tempExe, $true) }
    Move-Item -Force $tempExe $exePath
}
finally {
    $mutex.ReleaseMutex()
    $mutex.Dispose()
}
