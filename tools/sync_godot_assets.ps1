param(
    [string]$SourceRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) "approved_assets\aethel"),
    [string]$TargetRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) "godot\assets")
)

$ErrorActionPreference = "Stop"
$categories = @("env", "forts", "gems", "heroes", "spec", "symbols", "towers", "enemies", "ui")
$copied = 0

foreach ($cat in $categories) {
    $srcDir = Join-Path $SourceRoot $cat
    $dstDir = Join-Path $TargetRoot $cat
    if (-not (Test-Path $srcDir)) {
        Write-Warning "Missing source category: $srcDir"
        continue
    }
    New-Item -ItemType Directory -Force -Path $dstDir | Out-Null
    $files = Get-ChildItem -Path $srcDir -File | Where-Object {
        ($_.Extension -eq ".png" -and -not $_.Name.StartsWith("preview_")) -or
        ($_.Name -like "*_sheet.json")
    }
    foreach ($f in $files) {
        Copy-Item -Path $f.FullName -Destination (Join-Path $dstDir $f.Name) -Force
        $copied++
    }
}

Write-Output "Synced $copied asset files to $TargetRoot"
