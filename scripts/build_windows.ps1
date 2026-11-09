# =============================================================================
# Flutter Go - Windows build script
# =============================================================================
# Produces: cli\fluttergo\build\fluttergo.exe  (self-contained native binary)
#
# Pipeline: CLEAN -> PUB GET -> ANALYZE -> TEST -> COMPILE EXE -> SMOKE TEST
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File scripts\build_windows.ps1
#   powershell -ExecutionPolicy Bypass -File scripts\build_windows.ps1 -SkipTests
# =============================================================================
[CmdletBinding()]
param(
    [switch]$SkipTests
)

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot
$CliDir   = Join-Path $RepoRoot 'cli\fluttergo'
$BuildDir = Join-Path $CliDir 'build'
$ExePath  = Join-Path $BuildDir 'fluttergo.exe'

function Step($msg) { Write-Host "==> $msg" -ForegroundColor Cyan }

# --- Preconditions -----------------------------------------------------------
if (-not (Get-Command dart -ErrorAction SilentlyContinue)) {
    Write-Error 'Dart SDK not found on PATH. Install Dart (or Flutter, which bundles Dart) first.'
    exit 1
}
Step "Dart: $(dart --version 2>&1)"

Push-Location $CliDir
try {
    # --- CLEAN ---------------------------------------------------------------
    Step 'Cleaning previous build'
    if (Test-Path $BuildDir) { Remove-Item -Recurse -Force $BuildDir }
    New-Item -ItemType Directory -Force -Path $BuildDir | Out-Null

    # --- DEPENDENCIES ----------------------------------------------------------
    Step 'dart pub get'
    dart pub get
    if ($LASTEXITCODE -ne 0) { throw 'dart pub get failed' }

    # --- STATIC ANALYSIS -------------------------------------------------------
    Step 'dart analyze'
    dart analyze
    if ($LASTEXITCODE -ne 0) { throw 'dart analyze failed' }

    # --- TESTS -----------------------------------------------------------------
    if (-not $SkipTests) {
        Step 'dart test'
        dart test
        if ($LASTEXITCODE -ne 0) { throw 'dart test failed' }
    } else {
        Step 'Tests skipped (-SkipTests)'
    }

    # --- BUILD CLI ---------------------------------------------------------------
    Step 'dart compile exe -> fluttergo.exe'
    dart compile exe bin\fluttergo.dart -o $ExePath
    if ($LASTEXITCODE -ne 0) { throw 'dart compile exe failed' }

    # --- SMOKE TEST --------------------------------------------------------------
    Step 'Smoke test: fluttergo.exe --version'
    $version = & $ExePath --version
    if ($LASTEXITCODE -ne 0) { throw 'compiled binary failed to run' }
    Write-Host $version

    # --- Version consistency check ------------------------------------------------
    $pubspecVersion = (Select-String -Path 'pubspec.yaml' -Pattern '^version:\s*(.+)$').Matches[0].Groups[1].Value.Trim()
    if ($version -notmatch [regex]::Escape($pubspecVersion)) {
        throw "Version mismatch: pubspec.yaml says '$pubspecVersion' but binary reports '$version'. Update cli/fluttergo/lib/src/version.dart."
    }
    Step "Version consistency OK ($pubspecVersion)"

    Write-Host ''
    Write-Host "BUILD OK -> $ExePath" -ForegroundColor Green
    Write-Host ("Size: {0:N1} MB" -f ((Get-Item $ExePath).Length / 1MB))
}
finally {
    Pop-Location
}
