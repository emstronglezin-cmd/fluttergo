# =============================================================================
# Flutter Go — OPTIONAL external distribution hook
# =============================================================================
# Notifies an external distribution service that a new release artifact exists.
# This step is DISABLED unless BOTH environment variables are set:
#   DISTRIBUTION_API_KEY   (secret — never committed)
#   DISTRIBUTION_API_URL   (endpoint that accepts the release notification)
#
# The hook must NEVER fail a release when unconfigured: it exits 0 with a
# "skipped" message. It only fails when explicitly configured AND the upload
# genuinely errors.
#
# Usage:
#   powershell -File scripts\distribution_hook.ps1 -Version 0.8.0 `
#       -ArtifactPath dist\FlutterGo-Setup-0.8.0.exe `
#       -ReleaseUrl https://github.com/<owner>/<repo>/releases/tag/v0.8.0
# =============================================================================
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string]$Version,
    [Parameter(Mandatory)] [string]$ArtifactPath,
    [string]$ReleaseUrl = ''
)

$ErrorActionPreference = 'Stop'

$ApiKey = $env:DISTRIBUTION_API_KEY
$ApiUrl = $env:DISTRIBUTION_API_URL

if ([string]::IsNullOrWhiteSpace($ApiKey) -or [string]::IsNullOrWhiteSpace($ApiUrl)) {
    Write-Host 'Distribution hook: DISTRIBUTION_API_KEY / DISTRIBUTION_API_URL not configured — skipping (this is not an error).' -ForegroundColor Yellow
    exit 0
}

if (-not (Test-Path $ArtifactPath)) {
    Write-Error "Distribution hook: artifact not found: $ArtifactPath"
    exit 1
}

$sha256 = (Get-FileHash -Algorithm SHA256 $ArtifactPath).Hash.ToLowerInvariant()
$size   = (Get-Item $ArtifactPath).Length

$payload = @{
    product      = 'fluttergo'
    version      = $Version
    platform     = 'windows'
    artifactName = (Split-Path -Leaf $ArtifactPath)
    sha256       = $sha256
    sizeBytes    = $size
    releaseUrl   = $ReleaseUrl
} | ConvertTo-Json

Write-Host "Distribution hook: notifying $ApiUrl (version $Version)" -ForegroundColor Cyan
try {
    $resp = Invoke-RestMethod -Method Post -Uri $ApiUrl -Body $payload `
        -ContentType 'application/json' `
        -Headers @{ Authorization = "Bearer $ApiKey" } `
        -TimeoutSec 60
    Write-Host 'Distribution hook: notification accepted.' -ForegroundColor Green
    if ($resp) { Write-Host ($resp | ConvertTo-Json -Depth 4) }
    exit 0
} catch {
    Write-Error "Distribution hook: request failed — $($_.Exception.Message)"
    exit 1
}
