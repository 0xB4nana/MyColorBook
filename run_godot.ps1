param(
    [switch]$Play,
    [switch]$HeadlessTests
)

$ErrorActionPreference = "Stop"
$projectDir = Join-Path $PSScriptRoot "godot"
$godotGui = "E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
$godotCli = "E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"

if ($HeadlessTests) {
    & $godotCli --headless --path $projectDir -s res://tests/run_tests.gd
    exit $LASTEXITCODE
}

if ($Play) {
    Start-Process -FilePath $godotGui -ArgumentList @("--path", $projectDir)
} else {
    Start-Process -FilePath $godotGui -ArgumentList @("--editor", "--path", $projectDir)
}
