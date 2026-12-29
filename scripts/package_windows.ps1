# =============================================================================
# Flutter Go - Windows packaging script
# =============================================================================
# Produces:
#   dist\FlutterGo-Setup-<VERSION>.exe      (Inno Setup installer)
#   dist\FlutterGo-Portable-<VERSION>.zip   (portable zip, optional artifact)
#
# Requires:
#   - cli\fluttergo\build\fluttergo.exe (run scripts\build_windows.ps1 first)
#   - Inno Setup 6 (ISCC.exe). Install: choco install innosetup -y
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File scripts\package_windows.ps1
#   powershell -ExecutionPolicy Bypass -File scripts\package_windows.ps1 -Version 0.8.0
# =============================================================================
[CmdletBinding()]
param(
    [string]$Version
)

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot
$CliDir   = Join-Path $RepoRoot 'cli\fluttergo'
$ExePath  = Join-Path $CliDir 'build\fluttergo.exe'
$GuiDir   = Join-Path $RepoRoot 'gui'
$GuiRelease = Join-Path $GuiDir 'build\windows\x64\runner\Release'
$GuiExe   = Join-Path $GuiRelease 'fluttergo_desktop.exe'
$DistDir  = Join-Path $RepoRoot 'dist'
$IssFile  = Join-Path $RepoRoot 'installer\fluttergo.iss'

function Step($msg) { Write-Host "==> $msg" -ForegroundColor Cyan }

# --- Preconditions -----------------------------------------------------------
if (-not (Test-Path $ExePath)) {
    Write-Error "Missing $ExePath. Run scripts\build_windows.ps1 first."
    exit 1
}
if (-not (Test-Path $GuiExe)) {
    Write-Error "Missing $GuiExe. Run scripts\build_gui_windows.ps1 first (or let it run via CI)."
    exit 1
}

# Resolve version from pubspec.yaml if not provided.
if (-not $Version) {
    $Version = (Select-String -Path (Join-Path $CliDir 'pubspec.yaml') -Pattern '^version:\s*(.+)$').Matches[0].Groups[1].Value.Trim()
}
Step "Packaging version: $Version"

New-Item -ItemType Directory -Force -Path $DistDir | Out-Null

# --- Locate ISCC ---------------------------------------------------------------
$isccCandidates = @(
    (Get-Command ISCC.exe -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source),
    "$env:ProgramFiles(x86)\Inno Setup 6\ISCC.exe",
    "$env:ProgramFiles\Inno Setup 6\ISCC.exe",
    "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"
) | Where-Object { $_ -and (Test-Path $_) }
$Iscc = $isccCandidates | Select-Object -First 1

if (-not $Iscc) {
    Write-Error @'
Inno Setup 6 (ISCC.exe) not found.
Install it with one of:
  choco install innosetup -y
  winget install JRSoftware.InnoSetup
Then re-run this script.
'@
    exit 1
}
Step "Using ISCC: $Iscc"

# --- Build installer ------------------------------------------------------------
Step 'Compiling installer (Inno Setup)'
& $Iscc "/DAppVersion=$Version" $IssFile
if ($LASTEXITCODE -ne 0) { throw 'ISCC failed' }

$SetupExe = Join-Path $DistDir "FlutterGo-Setup-$Version.exe"
if (-not (Test-Path $SetupExe)) { throw "Expected artifact not found: $SetupExe" }

# --- Portable zip -----------------------------------------------------------------
Step 'Creating portable zip'
$PortableDir = Join-Path $env:TEMP "fluttergo-portable-$Version"
if (Test-Path $PortableDir) { Remove-Item -Recurse -Force $PortableDir }
New-Item -ItemType Directory -Force -Path $PortableDir | Out-Null
Copy-Item $ExePath (Join-Path $PortableDir 'fluttergo.exe')
New-Item -ItemType Directory -Force -Path (Join-Path $PortableDir 'gui') | Out-Null
Copy-Item (Join-Path $GuiRelease '*') (Join-Path $PortableDir 'gui') -Recurse -Force
Copy-Item (Join-Path $RepoRoot 'README.md') (Join-Path $PortableDir 'README.md')
Copy-Item (Join-Path $RepoRoot 'LICENSE') (Join-Path $PortableDir 'LICENSE.txt')
$PortableZip = Join-Path $DistDir "FlutterGo-Portable-$Version.zip"
if (Test-Path $PortableZip) { Remove-Item -Force $PortableZip }
Compress-Archive -Path (Join-Path $PortableDir '*') -DestinationPath $PortableZip
Remove-Item -Recurse -Force $PortableDir

# --- Report ---------------------------------------------------------------------
Write-Host ''
Write-Host 'PACKAGE OK' -ForegroundColor Green
Get-ChildItem $DistDir | ForEach-Object {
    Write-Host ("  {0}  ({1:N1} MB)" -f $_.FullName, ($_.Length / 1MB))
}
