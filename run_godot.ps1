param(
    [switch]$Play,
    [switch]$HeadlessTests,
    [switch]$UiTests,
    [switch]$Playgame,
    [switch]$LocalAiPlay,
    [switch]$Reimport,
    [string]$GodotPath = "",
    [string[]]$UserArgs = @()
)

$ErrorActionPreference = "Stop"
$projectDir = Join-Path $PSScriptRoot "godot"

if (-not $GodotPath -and $env:GODOT_BIN) {
    $GodotPath = $env:GODOT_BIN
}
if (-not $GodotPath) {
    $candidates = @(
        "E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe",
        "D:\Workspace\PERSONAL\antigravity\godot\Godot_v4.8-stable_win64.exe"
    )
    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate) {
            $GodotPath = $candidate
            break
        }
    }
}
if (-not $GodotPath) {
    $globMatches = @()
    foreach ($root in @("E:\Godot*", "D:\Workspace\PERSONAL\antigravity\godot")) {
        $items = Get-ChildItem -Path $root -ErrorAction SilentlyContinue
        foreach ($item in $items) {
            if ($item.PSIsContainer) {
                $globMatches += Get-ChildItem -LiteralPath $item.FullName -Filter "*win64.exe" -File -ErrorAction SilentlyContinue |
                    Where-Object { $_.Name -notlike "*_console.exe" }
            } elseif ($item.Name -like "*win64.exe" -and $item.Name -notlike "*_console.exe") {
                $globMatches += $item
            }
        }
    }
    $bestMatch = $globMatches | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($bestMatch) {
        $GodotPath = $bestMatch.FullName
    }
}
if (-not $GodotPath) {
    $cmd = Get-Command godot4, godot -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) {
        $GodotPath = $cmd.Source
    }
}
if (-not $GodotPath) {
    throw "Godot executable not found. Pass -GodotPath <path> or set GODOT_BIN."
}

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
$needsClassCache = -not (Test-Path -LiteralPath $classCache -PathType Leaf)
if (-not $needsClassCache) {
    $cacheText = Get-Content -LiteralPath $classCache -Raw -ErrorAction SilentlyContinue
    $scriptsDir = Join-Path $projectDir "scripts"
    if (Test-Path -LiteralPath $scriptsDir -PathType Container) {
        $gdFiles = Get-ChildItem -LiteralPath $scriptsDir -Filter "*.gd" -File -Recurse -ErrorAction SilentlyContinue
        foreach ($gdFile in $gdFiles) {
            $match = Select-String -LiteralPath $gdFile.FullName -Pattern '^\s*class_name\s+([A-Za-z_][A-Za-z0-9_]*)' | Select-Object -First 1
            if ($match) {
                $clsName = $match.Matches[0].Groups[1].Value
                if (-not $cacheText -or ($cacheText -notmatch ('"class"\s*:\s*&"' + [regex]::Escape($clsName) + '"'))) {
                    $needsClassCache = $true
                    break
                }
            }
        }
    }
}
if ($Reimport -or (($Play -or $HeadlessTests -or $UiTests -or $Playgame -or $LocalAiPlay) -and $needsClassCache)) {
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
