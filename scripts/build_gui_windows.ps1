# =============================================================================
# Flutter Go Desktop (GUI) — Windows build script
# =============================================================================
# Produces: gui\build\windows\x64\runner\Release\fluttergo_desktop.exe
#
# Pipeline: PUB GET -> ANALYZE -> TEST -> BUILD WINDOWS RELEASE -> SMOKE TEST
# The CLI (scripts\build_windows.ps1) stays independent; this script only
# concerns the Flutter for Windows desktop app.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File scripts\build_gui_windows.ps1
#   powershell -ExecutionPolicy Bypass -File scripts\build_gui_windows.ps1 -SkipTests
# =============================================================================
[CmdletBinding()]
param(
    [switch]$SkipTests
)

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot
$GuiDir   = Join-Path $RepoRoot 'gui'
$ReleaseDir = Join-Path $GuiDir 'build\windows\x64\runner\Release'
$ExePath  = Join-Path $ReleaseDir 'fluttergo_desktop.exe'

function Step($msg) { Write-Host "==> $msg" -ForegroundColor Cyan }

# --- Preconditions -----------------------------------------------------------
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    Write-Error 'flutter not found on PATH. Install the Flutter SDK (stable) with Windows desktop support.'
    exit 1
}
Step "Flutter: $(flutter --version 2>&1 | Select-Object -First 1)"

Push-Location $GuiDir
try {
    # --- DEPENDENCIES ----------------------------------------------------------
    Step 'flutter pub get'
    flutter pub get
    if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed' }

    # --- STATIC ANALYSIS -------------------------------------------------------
    Step 'flutter analyze (infos tolerated, no warnings/errors allowed)'
    flutter analyze --no-fatal-infos
    if ($LASTEXITCODE -ne 0) { throw 'flutter analyze failed' }

    # --- TESTS -----------------------------------------------------------------
    if (-not $SkipTests) {
        Step 'flutter test'
        flutter test
        if ($LASTEXITCODE -ne 0) { throw 'flutter test failed' }
    } else {
        Step 'Tests skipped (-SkipTests)'
    }

    # --- BUILD -------------------------------------------------------------------
    Step 'flutter build windows --release'
    flutter build windows --release
    if ($LASTEXITCODE -ne 0) { throw 'flutter build windows failed' }

    if (-not (Test-Path $ExePath)) { throw "Expected artifact not found: $ExePath" }

    # --- SMOKE TEST --------------------------------------------------------------
    Step 'Smoke test: fluttergo_desktop.exe --smoke-test (boot + exit 0)'
    $proc = Start-Process -FilePath $ExePath -ArgumentList '--smoke-test' -PassThru -WindowStyle Hidden
    $proc | Wait-Process -Timeout 30 -ErrorAction SilentlyContinue
    if (-not $proc.HasExited) {
        $proc.Kill()
        throw 'smoke test timed out (30s)'
    }
    if ($proc.ExitCode -ne 0) { throw "smoke test exited with code $($proc.ExitCode)" }
    Write-Host 'Smoke test OK'

    Step "Version: $((Select-String -Path 'pubspec.yaml' -Pattern '^version:\s*(.+)$').Matches[0].Groups[1].Value.Trim())"
    Write-Host ''
    Write-Host "BUILD OK -> $ExePath" -ForegroundColor Green
    $total = (Get-ChildItem $ReleaseDir -Recurse -File | Measure-Object -Property Length -Sum).Sum
    Write-Host ("Bundle size: {0:N1} MB" -f ($total / 1MB))
}
finally {
    Pop-Location
}
