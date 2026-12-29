# =============================================================================
# Flutter Go - installation verification script
# =============================================================================
# Verifies either:
#   1. an INSTALLED Flutter Go (default): finds fluttergo on PATH or in the
#      default install dir, checks --version, doctor exit behavior.
#   2. a built ARTIFACT (-Artifact <path to FlutterGo-Setup-*.exe>): performs a
#      SILENT install into the default per-user location, verifies the binary,
#      then optionally uninstalls (-Uninstall).
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File scripts\verify_installation.ps1
#   powershell -ExecutionPolicy Bypass -File scripts\verify_installation.ps1 `
#       -Artifact dist\FlutterGo-Setup-0.8.0.exe -Uninstall
# =============================================================================
[CmdletBinding()]
param(
    [string]$Artifact,
    [switch]$Uninstall
)

$ErrorActionPreference = 'Stop'
$InstallDir = Join-Path $env:LOCALAPPDATA 'Programs\FlutterGo'
$Failures = 0

function Check($name, [scriptblock]$block) {
    try {
        & $block
        Write-Host "[PASS] $name" -ForegroundColor Green
    } catch {
        Write-Host "[FAIL] $name - $($_.Exception.Message)" -ForegroundColor Red
        $script:Failures++
    }
}

# --- Optional: silent install of the artifact --------------------------------
if ($Artifact) {
    if (-not (Test-Path $Artifact)) { Write-Error "Artifact not found: $Artifact"; exit 1 }
    Write-Host "==> Silent install: $Artifact" -ForegroundColor Cyan
    # PATH integration is automatic (no task to select) - plain silent install.
    $p = Start-Process -FilePath (Resolve-Path $Artifact) `
        -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART' `
        -Wait -PassThru
    if ($p.ExitCode -ne 0) { Write-Error "Installer exited with code $($p.ExitCode)"; exit 1 }
    Write-Host '==> Install finished' -ForegroundColor Cyan
}

# --- Locate the installed binary ----------------------------------------------
$Exe = $null
$cmd = Get-Command fluttergo -ErrorAction SilentlyContinue
if ($cmd) { $Exe = $cmd.Source }
if (-not $Exe -and (Test-Path (Join-Path $InstallDir 'fluttergo.exe'))) {
    $Exe = Join-Path $InstallDir 'fluttergo.exe'
    Write-Host "NOTE: fluttergo not on PATH of THIS shell (PATH changes need a new terminal)." -ForegroundColor Yellow
    Write-Host "      Using install dir directly: $Exe" -ForegroundColor Yellow
}
if (-not $Exe) {
    Write-Host '[FAIL] fluttergo.exe not found (neither on PATH nor in the default install dir).' -ForegroundColor Red
    exit 1
}
Write-Host "==> Verifying binary: $Exe" -ForegroundColor Cyan

# --- Checks ---------------------------------------------------------------------
Check 'fluttergo --version runs and reports a version' {
    $v = & $Exe --version
    if ($LASTEXITCODE -ne 0) { throw "exit code $LASTEXITCODE" }
    if ($v -notmatch 'Flutter Go CLI \d+\.\d+\.\d+') { throw "unexpected output: $v" }
    Write-Host "       $v"
}

Check 'fluttergo help runs' {
    & $Exe help | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "exit code $LASTEXITCODE" }
}

Check 'fluttergo doctor runs without crashing' {
    # doctor writes its failure summary to stderr and exits 1 when required
    # checks fail (e.g. bare CI runners without Flutter/Android). We do NOT
    # redirect stderr in any way: in Windows PowerShell 5.1 ANY redirection
    # turns native stderr into ErrorRecords (terminating under
    # $ErrorActionPreference='Stop'). stderr simply passes through to the
    # console; stdout (the report) is captured.
    $output = & $Exe doctor | Out-String
    # Exit 0 = healthy machine, exit 1 = ran fine but some required checks failed.
    if ($LASTEXITCODE -notin @(0, 1)) { throw "exit code $LASTEXITCODE" }
    if ($output -notmatch 'Flutter Go') { throw 'doctor produced no diagnostic output' }
}

Check 'binary works from a directory OUTSIDE the repository' {
    Push-Location $env:TEMP
    try {
        & $Exe --version | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "exit code $LASTEXITCODE" }
    } finally { Pop-Location }
}

Check 'user PATH contains the install dir (registry - visible to NEW shells)' {
    $userPath = (Get-ItemProperty -Path 'HKCU:\Environment' -Name Path -ErrorAction SilentlyContinue).Path
    if (-not $userPath -or ($userPath -notlike "*$InstallDir*")) {
        throw 'install dir not in HKCU\Environment\Path (automatic PATH integration failed)'
    }
}

Check 'no duplicate PATH entries for the install dir' {
    $userPath = (Get-ItemProperty -Path 'HKCU:\Environment' -Name Path -ErrorAction SilentlyContinue).Path
    $hits = ($userPath -split ';' | Where-Object { $_.TrimEnd('\') -ieq $InstallDir.TrimEnd('\') }).Count
    if ($hits -gt 1) { throw "found $hits duplicate entries" }
}

# --- GUI (Flutter Go Desktop) checks --------------------------------------------
$GuiDir = Join-Path $InstallDir 'gui'
$GuiExe = Join-Path $GuiDir 'fluttergo_desktop.exe'

Check 'Flutter Go Desktop installed (gui\fluttergo_desktop.exe)' {
    if (-not (Test-Path $GuiExe)) { throw "not found: $GuiExe" }
    $sizeMb = '{0:N1}' -f ((Get-Item $GuiExe).Length / 1MB)
    Write-Host "       $GuiExe ($sizeMb MB)" 
}

Check 'GUI bundle complete (flutter_windows.dll present)' {
    if (-not (Test-Path (Join-Path $GuiDir 'flutter_windows.dll'))) {
        throw 'flutter_windows.dll missing — GUI bundle is incomplete'
    }
}

Check 'GUI smoke test (--smoke-test exits 0)' {
    $p = Start-Process -FilePath $GuiExe -ArgumentList '--smoke-test' -PassThru -WindowStyle Hidden
    $p | Wait-Process -Timeout 30 -ErrorAction SilentlyContinue
    if (-not $p.HasExited) { $p.Kill(); throw 'GUI smoke test timed out (30s)' }
    if ($p.ExitCode -ne 0) { throw "GUI smoke test exited with code $($p.ExitCode)" }
}

# --- Optional: uninstall + verify cleanup ---------------------------------------
if ($Uninstall) {
    $uninst = Join-Path $InstallDir 'unins000.exe'
    Check 'uninstaller exists' {
        if (-not (Test-Path $uninst)) { throw "not found: $uninst" }
    }
    if (Test-Path $uninst) {
        # Diagnostic: identify anything still holding the CLI binary. A locked
        # file is the only realistic reason an uninstaller leaves it behind,
        # and guessing is not an option when a user reports it.
        $lockedBy = Get-Process -ErrorAction SilentlyContinue |
            Where-Object { $_.Path -and $_.Path -like "$InstallDir*" } |
            Select-Object -ExpandProperty Path -Unique
        if ($lockedBy) {
            Write-Host "NOTE: processes running from the install dir: $($lockedBy -join ', ')" -ForegroundColor Yellow
        }
        Write-Host '==> Silent uninstall' -ForegroundColor Cyan
        Start-Process -FilePath $uninst -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART' -Wait
        # The Inno uninstaller copies itself to %TEMP% and returns immediately:
        # -Wait only covers the launcher, so waiting a fixed delay would race
        # against the actual deletion. Wait for the directory to disappear
        # (60 s max) before asserting anything.
        $deadline = (Get-Date).AddSeconds(60)
        while ((Test-Path (Join-Path $InstallDir 'fluttergo.exe')) -and ((Get-Date) -lt $deadline)) {
            Start-Sleep -Milliseconds 500
        }
        Check 'install dir removed after uninstall' {
            $exe = Join-Path $InstallDir 'fluttergo.exe'
            if (Test-Path $exe) {
                # Report WHY it survived: sharing violation (still open) and the
                # plain delete outcome are different defects.
                $reason = 'unknown'
                try {
                    $fs = [System.IO.File]::Open($exe, 'Open', 'ReadWrite', 'None')
                    $fs.Close()
                    $reason = 'file is not locked (deletion was skipped)'
                } catch {
                    $reason = "file is locked: $($_.Exception.Message)"
                }
                $holders = Get-Process -ErrorAction SilentlyContinue |
                    Where-Object { $_.Path -eq $exe } |
                    ForEach-Object { "$($_.ProcessName) (pid $($_.Id))" }
                try {
                    Remove-Item $exe -Force -ErrorAction Stop
                    $reason = "$reason; manual deletion then succeeded"
                } catch {
                    $reason = "$reason; manual deletion failed: $($_.Exception.Message)"
                }
                $holderText = if ($holders) { " holders: $($holders -join ', ')" } else { '' }
                throw "fluttergo.exe still present after uninstall - $reason$holderText"
            }
        }
        Check 'uninstall entry removed from "Apps & features"' {
            $key = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{{7F3D9A52-1B7C-4E7D-9C1E-8A4B2D6C0E9F}_is1"
            if (Test-Path $key) { throw 'uninstall registry entry still present' }
        }
        Check 'Flutter Go Desktop removed after uninstall' {
            if (Test-Path (Join-Path $InstallDir 'gui\fluttergo_desktop.exe')) { throw 'gui\fluttergo_desktop.exe still present' }
        }
        Check 'PATH entry removed after uninstall' {
            $userPath = (Get-ItemProperty -Path 'HKCU:\Environment' -Name Path -ErrorAction SilentlyContinue).Path
            if ($userPath -and ($userPath -split ';' | Where-Object { $_.TrimEnd('\') -ieq $InstallDir.TrimEnd('\') })) {
                throw 'install dir still in user PATH'
            }
        }
    }
}

# --- Result -----------------------------------------------------------------------
Write-Host ''
if ($Failures -eq 0) {
    Write-Host 'VERIFICATION OK - all checks passed.' -ForegroundColor Green
    exit 0
} else {
    Write-Host "VERIFICATION FAILED - $Failures check(s) failed." -ForegroundColor Red
    exit 1
}
