param(
    [switch]$Play,
    [switch]$HeadlessTests,
    [switch]$UiTests,
    [switch]$Playgame,
    [switch]$LocalAiPlay,
    [switch]$Reimport,
    [string]$GodotPath = $(if ($env:GODOT_BIN) { $env:GODOT_BIN } else { "D:\Workspace\PERSONAL\antigravity\godot\Godot_v4.8-stable_win64.exe" }),
    [string[]]$UserArgs = @()
)

$ErrorActionPreference = "Stop"
$projectDir = Join-Path $PSScriptRoot "godot"

if (Test-Path -LiteralPath $GodotPath -PathType Container) {
    $guiItem = Get-ChildItem -LiteralPath $GodotPath -Filter "*win64.exe" -File | Where-Object { $_.Name -notlike "*_console.exe" } | Select-Object -First 1
    $cliItem = Get-ChildItem -LiteralPath $GodotPath -Filter "*_console.exe" -File | Select-Object -First 1
    if (-not $guiItem) {
        throw "Godot executable not found in folder: $GodotPath"
    }
    $godotGui = $guiItem.FullName
    $godotCli = if ($cliItem) { $cliItem.FullName } else { $godotGui }
} else {
    $godotGui = $GodotPath
    $candidateCli = $godotGui -replace '\.exe$', '_console.exe'
    $godotCli = if (Test-Path -LiteralPath $candidateCli -PathType Leaf) { $candidateCli } else { $godotGui }
}

if (-not (Test-Path -LiteralPath $godotGui -PathType Leaf)) {
    throw "Godot executable not found: $godotGui"
}

$classCache = Join-Path $projectDir ".godot\global_script_class_cache.cfg"
if ($Reimport -or (($Play -or $HeadlessTests -or $UiTests -or $Playgame -or $LocalAiPlay) -and -not (Test-Path -LiteralPath $classCache -PathType Leaf))) {
    Write-Output "Importing Godot project assets and class cache..."
    & $godotCli --headless --path $projectDir --import
    if ($LASTEXITCODE -ne 0) {
        throw "Godot project import failed with exit code $LASTEXITCODE"
    }
}

if ($HeadlessTests) {
    & $godotCli --headless --path $projectDir -s res://tests/run_tests.gd
    exit $LASTEXITCODE
}

if ($UiTests) {
    & $godotCli --headless --path $projectDir -s res://tests/popup_ui_test.gd
    exit $LASTEXITCODE
}

$expandedUserArgs = @()
foreach ($ua in $UserArgs) {
    if ($ua -match '\s+--') {
        $expandedUserArgs += ($ua -split '\s+')
    } elseif ($ua -match ',--') {
        $expandedUserArgs += ($ua -split ',(?=--)')
    } elseif ($ua) {
        $expandedUserArgs += $ua
    }
}

if ($Playgame) {
    $cliArgs = @("--headless", "--path", $projectDir, "-s", "res://tests/feature_playgame_runner.gd")
    if ($expandedUserArgs.Count -gt 0) {
        $cliArgs += "--"
        $cliArgs += $expandedUserArgs
    }
    & $godotCli @cliArgs
    exit $LASTEXITCODE
}

if ($LocalAiPlay) {
    $cliArgs = @("--headless", "--path", $projectDir, "-s", "res://tests/local_ai_player.gd")
    if ($expandedUserArgs.Count -gt 0) {
        $cliArgs += "--"
        $cliArgs += $expandedUserArgs
    }
    & $godotCli @cliArgs
    exit $LASTEXITCODE
}

$argList = if ($Play) { @("--path", $projectDir) } else { @("--editor", "--path", $projectDir) }
if ($expandedUserArgs.Count -gt 0) {
    $argList += "--"
    $argList += $expandedUserArgs
}
Start-Process -FilePath $godotGui -ArgumentList $argList
