param(
    [ValidateSet("bot", "ai_state", "ai_vision")]
    [string]$PlayerMode = "bot",
    [string]$Seeds = "504,707,909",
    [int]$MaxWaves = 15,
    [string]$Strategies = "balanced,spin_heavy,builder_focus",
    [string]$Until = "",
    [double]$DurationMinutes = 0,
    [int]$MaxRounds = 0,
    [int]$IntervalSeconds = 5,
    [int]$VisionMaxSteps = 20,
    [int]$AiMaxDecisions = 220,
    [switch]$IncludeComputerUse,
    [switch]$LaunchGui,
    [switch]$WithLocalAI,
    [switch]$AuditEveryRound,
    [switch]$FallbackOnAiError,
    [string]$ReportOutPath = ""
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$runGodot = Join-Path $repoRoot "run_godot.ps1"
$lines = New-Object System.Collections.Generic.List[string]

function Emit([string]$msg) {
    Write-Output $msg
    $lines.Add($msg)
}

function Get-IsoNow() {
    return (Get-Date).ToString("yyyy-MM-ddTHH:mm:sszzz")
}

$hasTimeLimit = $false
$stopAt = $null
if ($Until) {
    $stopAt = [datetime]::Parse($Until)
    if ($stopAt -le (Get-Date) -and $Until -match '^\d{1,2}:\d{2}(:\d{2})?$') {
        $stopAt = $stopAt.AddDays(1)
    }
    $hasTimeLimit = $true
} elseif ($DurationMinutes -gt 0) {
    $stopAt = (Get-Date).AddMinutes($DurationMinutes)
    $hasTimeLimit = $true
}

$effectiveMaxRounds = if ($MaxRounds -gt 0) { $MaxRounds } elseif ($hasTimeLimit) { 999999 } else { 1 }
$baseSeeds = @($Seeds -split "," | ForEach-Object { $_.Trim() } | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ })
if ($baseSeeds.Count -eq 0) { $baseSeeds = @(504) }

Emit "# Feature-Based Test & Playgame Telemetry Report"
Emit ""
Emit "- **Generated At:** ``$(Get-IsoNow)``"
Emit "- **PlayerMode:** ``$PlayerMode`` | **Base Seeds:** ``$Seeds`` | **Max Waves:** ``$MaxWaves`` | **Strategies:** ``$Strategies``"
if (($WithLocalAI -or $PlayerMode -eq "ai_state" -or $PlayerMode -eq "ai_vision") -and (-not $env:LOCAL_AI_API_KEY) -and (-not $env:STRATA_API_KEY)) {
    Emit "- **[WARN]** ``LOCAL_AI_API_KEY`` / ``STRATA_API_KEY`` is not set in this shell — live AI calls may return HTTP 401."
}
if ($hasTimeLimit) {
    Emit "- **Continuous Loop:** Stop at ``$($stopAt.ToString('yyyy-MM-ddTHH:mm:sszzz'))`` (MaxRounds: ``$effectiveMaxRounds``, Interval: ``${IntervalSeconds}s``)"
}
Emit ""

# ==============================================================================
# STAGE 1: FEATURE-BASED TESTING (HARD GATE BEFORE PLAYGAME)
# ==============================================================================
Emit "## Stage 1 — Feature-Based Testing"
Emit ""

$t1Start = Get-IsoNow
$unitOut = (& $runGodot -HeadlessTests 2>&1) | Out-String
$unitExit = $LASTEXITCODE
$unitPass = ($unitExit -eq 0 -and $unitOut -match "ALL_TESTS_PASSED")
$t1UnitDone = Get-IsoNow

$uiOut = (& $runGodot -UiTests 2>&1) | Out-String
$uiExit = $LASTEXITCODE
$uiPass = ($uiExit -eq 0 -and $uiOut -match "Popup UI failures:\s*0")
$t1UiDone = Get-IsoNow

$cuPass = $true
$cuNote = "skipped"
if ($IncludeComputerUse) {
    $cuScript = Join-Path $repoRoot "tools\computer_use_playtest.ps1"
    $null = (& powershell -ExecutionPolicy Bypass -File $cuScript -Seed $baseSeeds[0] 2>&1) | Out-String
    $cuPass = ($LASTEXITCODE -eq 0)
    $cuNote = if ($cuPass) { "PASS" } else { "FAIL" }
}

$features = @(
    @{ Id = "F01"; Name = "Slot 4x5 & Ink Economy"; Suites = "run_tests.gd Suites 1, 5, 11"; Status = $(if ($unitPass) { "PASS" } else { "FAIL" }); At = $t1UnitDone },
    @{ Id = "F02"; Name = "Color Mixing, Recipes & Research"; Suites = "run_tests.gd Suites 2, 3, 12"; Status = $(if ($unitPass) { "PASS" } else { "FAIL" }); At = $t1UnitDone },
    @{ Id = "F03"; Name = "Builder/Researcher Draft, Bench & Merge"; Suites = "run_tests.gd Suites 4, 6, 7"; Status = $(if ($unitPass) { "PASS" } else { "FAIL" }); At = $t1UnitDone },
    @{ Id = "F04"; Name = "16-Wall Citadel, Combat & Timed Builders"; Suites = "run_tests.gd Suites 8, 9, 13"; Status = $(if ($unitPass) { "PASS" } else { "FAIL" }); At = $t1UnitDone },
    @{ Id = "F05"; Name = "Tax Cycles, Debt Strikes, Shop & Victory"; Suites = "run_tests.gd Suite 10"; Status = $(if ($unitPass) { "PASS" } else { "FAIL" }); At = $t1UnitDone },
    @{ Id = "F06"; Name = "3D Diorama UI, Overlays, Replay & Dev Feedback"; Suites = "run_tests.gd Suite 14 + popup_ui_test.gd (CU: $cuNote)"; Status = $(if ($unitPass -and $uiPass -and $cuPass) { "PASS" } else { "FAIL" }); At = $t1UiDone }
)

Emit "| Feature | Area | Verification Suites | Status | Verified At |"
Emit "| :--- | :--- | :--- | :---: | :--- |"
foreach ($f in $features) {
    Emit "| **$($f.Id)** | $($f.Name) | ``$($f.Suites)`` | **$($f.Status)** | ``$($f.At)`` |"
}
Emit ""
Emit "- Stage 1 started at ``$t1Start``, unit exit=``$unitExit``, UI exit=``$uiExit``"

if (-not ($unitPass -and $uiPass -and $cuPass)) {
    Emit ""
    Emit "**GATE BLOCKED:** Stage 1 feature tests failed. Stopping before Stage 2 Playgame."
    if ($ReportOutPath) {
        $parent = Split-Path -Parent $ReportOutPath
        if ($parent) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
        Set-Content -LiteralPath $ReportOutPath -Value ($lines -join "`n") -Encoding UTF8
    }
    exit 1
}

function Analyze-PlaytestJsonl([string]$path) {
    $evList = New-Object System.Collections.Generic.List[object]
    foreach ($raw in (Get-Content -LiteralPath $path -Encoding UTF8)) {
        $t = $raw.Trim()
        if ($t) {
            try { $evList.Add(($t | ConvertFrom-Json)) } catch {}
        }
    }
    $spins = @($evList | Where-Object { $_.ev -eq "spin" })
    $mixes = @($evList | Where-Object { $_.ev -eq "color_mix" })
    $taxEv = @($evList | Where-Object { $_.ev -eq "tax" })
    $shopBuys = @($evList | Where-Object { $_.ev -eq "shop" -and $_.data.action -eq "buy" })
    $waveEnds = @($evList | Where-Object { $_.ev -eq "wave_end" })
    $runEnd = @($evList | Where-Object { $_.ev -eq "run_end" }) | Select-Object -Last 1

    $spinCostB = 0; $spinCostW = 0
    $spinGainB = 0; $spinGainW = 0; $spinGainChroma = 0
    foreach ($sp in $spins) {
        $c = [int]$sp.data.cost_bw
        $spinCostB += $c; $spinCostW += $c
        if ($sp.data.pigments_gained) {
            foreach ($prop in $sp.data.pigments_gained.PSObject.Properties) {
                $val = [int]$prop.Value
                if ($prop.Name -eq "black") { $spinGainB += $val }
                elseif ($prop.Name -eq "white") { $spinGainW += $val }
                else { $spinGainChroma += $val }
            }
        }
    }

    $combatGainB = 0; $combatGainW = 0
    $totalBreaches = 0; $earlyBreaches = 0; $earlyLeaks = 0
    $totalHpLost = 0; $totalSpawned = 0; $totalKilled = 0; $totalLeaked = 0
    foreach ($we in $waveEnds) {
        $wNum = [int]$we.wave
        $combatGainB += [int]$we.data.black_earned
        $combatGainW += [int]$we.data.white_earned
        $totalHpLost += [int]$we.data.city_hp_lost
        $brCnt = if ($we.data.walls_breached) { @($we.data.walls_breached).Count } else { 0 }
        $totalBreaches += $brCnt
        if ($wNum -le 5 -and $brCnt -gt 0) { $earlyBreaches += $brCnt }
        if ($we.data.enemies_spawned) {
            foreach ($p in $we.data.enemies_spawned.PSObject.Properties) { $totalSpawned += [int]$p.Value }
        }
        if ($we.data.enemies_killed) {
            foreach ($p in $we.data.enemies_killed.PSObject.Properties) { $totalKilled += [int]$p.Value }
        }
        $wLeaked = 0
        if ($we.data.enemies_leaked) {
            foreach ($p in $we.data.enemies_leaked.PSObject.Properties) { $wLeaked += [int]$p.Value }
        }
        $totalLeaked += $wLeaked
        if ($wNum -le 3 -and $wLeaked -gt 0) { $earlyLeaks += $wLeaked }
    }

    $mixOk = @($mixes | Where-Object { $_.data.success -eq $true }).Count
    $debtCycles = @($taxEv | Where-Object { $_.data.debt_strike -eq $true -or [int]$_.data.debt_strikes -gt 0 }).Count
    $nSp = [Math]::Max(1, $spins.Count)
    $avgNetB = [Math]::Round(($spinGainB - $spinCostB) / $nSp, 2)
    $avgNetW = [Math]::Round(($spinGainW - $spinCostW) / $nSp, 2)
    $avgChroma = [Math]::Round($spinGainChroma / $nSp, 2)

    $flags = @()
    if ($spins.Count -gt 0 -and ($avgNetB -lt -0.5 -or $avgNetW -lt -0.5)) {
        $flags += "HIGH_SPIN_DRAIN (avg net B=$avgNetB, W=$avgNetW per spin)"
    }
    if ($debtCycles -gt 0) { $flags += "TAX_DEBT_TRIGGERED ($debtCycles tax events with debt)" }
    if ($earlyBreaches -gt 0) { $flags += "EARLY_WALL_BREACH ($earlyBreaches breaches in W1-W5)" }
    if ($earlyLeaks -gt 0) { $flags += "EARLY_LEAKS ($earlyLeaks leaks in W1-W3)" }
    if ($waveEnds.Count -ge 10 -and $mixes.Count -eq 0) { $flags += "NO_COLOR_MIX_BY_W10" }

    return @{
        File = Split-Path -Leaf $path
        Outcome = if ($runEnd) { [string]$runEnd.data.outcome } else { "(active/unknown)" }
        Wave = if ($runEnd) { [int]$runEnd.wave } else { $waveEnds.Count }
        Events = $evList.Count
        WavesDone = $waveEnds.Count
        Spins = $spins.Count
        SpinGainB = $spinGainB; SpinGainW = $spinGainW
        SpinCostB = $spinCostB; SpinCostW = $spinCostW
        AvgNetB = $avgNetB; AvgNetW = $avgNetW; AvgChroma = $avgChroma
        CombatGainB = $combatGainB; CombatGainW = $combatGainW
        MixOk = $mixOk; MixTotal = $mixes.Count
        TaxEvents = $taxEv.Count; ShopBuys = $shopBuys.Count
        Spawned = $totalSpawned; Killed = $totalKilled; Leaked = $totalLeaked
        HpLost = $totalHpLost; Breaches = $totalBreaches
        Flags = $flags
    }
}

# ==============================================================================
# STAGE 2: PLAYGAME LOOP (bot / ai_state / ai_vision) -> TELEMETRY & BALANCE
# ==============================================================================
if ($LaunchGui) {
    Emit ""
    Emit "- Launching interactive Godot GUI (telemetry logging ON -> ``godot/logs/playtest_*.jsonl``)..."
    & $runGodot -Play
}

$allLogs = New-Object System.Collections.Generic.List[string]
$allAnalyses = New-Object System.Collections.Generic.List[hashtable]
$allFlags = New-Object System.Collections.Generic.List[string]
$roundsCompleted = 0
$testerScript = Join-Path $repoRoot "tools\local_ai_game_tester.ps1"
$visionScript = Join-Path $repoRoot "tools\local_ai_vision_player.ps1"

for ($round = 1; $round -le $effectiveMaxRounds; $round++) {
    if ($hasTimeLimit -and $round -gt 1 -and (Get-Date) -ge $stopAt) {
        break
    }
    $roundSeedsArr = @($baseSeeds | ForEach-Object { $_ + ($round - 1) * 1000 })
    $roundSeeds = $roundSeedsArr -join ","
    $rStart = Get-IsoNow

    Emit ""
    Emit "## Stage 2 — Round $round (``$PlayerMode`` · seeds=``$roundSeeds`` · started ``$rStart``)"
    Emit ""

    $pgOut = @()
    if ($PlayerMode -eq "bot") {
        $pgOut = (& $runGodot -Playgame -UserArgs @("--seeds=$roundSeeds", "--max-waves=$MaxWaves", "--strategies=$Strategies") 2>&1)
        if ($LASTEXITCODE -ne 0) {
            Emit "**ERROR:** bot playgame failed with exit code $LASTEXITCODE"
            Emit ($pgOut | Out-String)
            exit $LASTEXITCODE
        }
    } elseif ($PlayerMode -eq "ai_state") {
        $pgOut = (& $runGodot -LocalAiPlay -UserArgs @("--seeds=$roundSeeds", "--max-waves=$MaxWaves", "--max-decisions=$AiMaxDecisions") 2>&1)
        if ($LASTEXITCODE -ne 0) {
            Emit "**ERROR:** ai_state playgame failed with exit code $LASTEXITCODE"
            Emit ($pgOut | Out-String)
            exit $LASTEXITCODE
        }
    } else {
        $vArgs = @{ Seed = $roundSeedsArr[0]; MaxSteps = $VisionMaxSteps }
        if ($FallbackOnAiError) { $vArgs["FallbackOnAiError"] = $true }
        $pgOut = (& $visionScript @vArgs 2>&1)
    }

    $logPaths = @()
    $summaries = @()
    foreach ($ln in $pgOut) {
        $s = [string]$ln
        if ($s.StartsWith("PLAYGAME_LOG: ")) {
            $lp = $s.Substring(14).Trim()
            $logPaths += $lp
            $allLogs.Add($lp)
        } elseif ($s.StartsWith("PLAYGAME_SUMMARY: ")) {
            $summaries += ($s.Substring(18).Trim() | ConvertFrom-Json)
        } elseif ($s.StartsWith("VISION_REPORT: ") -or $s.StartsWith("NOTE ")) {
            Emit "- $s"
        }
    }

    if ($summaries.Count -gt 0) {
        Emit "| Seed | Mode/Strategy | Outcome | Wave (Cycle) | HP | Spins | Deck | Relics | Color% | End B/W | Debt | AI Used/FB |"
        Emit "| ---: | :--- | :--- | :---: | :---: | ---: | ---: | ---: | ---: | :---: | ---: | :---: |"
        foreach ($sm in $summaries) {
            $aiCol = if ($null -ne $sm.ai_used) { "$($sm.ai_used)/$($sm.ai_fallbacks)" } else { "-" }
            Emit "| $($sm.seed) | ``$($sm.strategy)`` | ``$($sm.outcome)`` | W$($sm.wave) (C$($sm.tax_cycle)) | $($sm.city_hp)/$($sm.max_city_hp) | $($sm.total_spins) | $($sm.deck_size) | $($sm.relics_count) | $($sm.page_color_pct)% | $($sm.black)/$($sm.white) | $($sm.debt_strikes) | $aiCol |"
        }
        Emit ""
    }

    Emit "| Log File | Events | Spins | Net/Spin (B/W) | Chroma/Spin | Combat +(B/W) | Mix (Ok/All) | Shop | Spawn/Kill/Leak | HP Lost | Breaches |"
    Emit "| :--- | ---: | ---: | :---: | ---: | :---: | :---: | ---: | :---: | ---: | ---: |"
    foreach ($lp in $logPaths) {
        if (-not (Test-Path -LiteralPath $lp -PathType Leaf)) { continue }
        $a = Analyze-PlaytestJsonl $lp
        $allAnalyses.Add($a)
        Emit "| ``$($a.File)`` | $($a.Events) | $($a.Spins) | $($a.AvgNetB)/$($a.AvgNetW) | $($a.AvgChroma) | +$($a.CombatGainB)/+$($a.CombatGainW) | $($a.MixOk)/$($a.MixTotal) | $($a.ShopBuys) | $($a.Spawned)/$($a.Killed)/$($a.Leaked) | -$($a.HpLost) | $($a.Breaches) |"
        foreach ($fl in $a.Flags) {
            $allFlags.Add("R$round ``$($a.File)``: $fl")
        }
    }

    if ($WithLocalAI -and $AuditEveryRound -and $logPaths.Count -gt 0) {
        Emit ""
        Emit "### Stage 3 — Local AI Audit (Round $round)"
        $newestLog = $logPaths[$logPaths.Count - 1]
        $prevEap = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        try {
            $aiOut = (& powershell -ExecutionPolicy Bypass -File $testerScript -AuditPlaytestLog -PlaytestLogPath $newestLog 2>&1) | Out-String
            if ($LASTEXITCODE -ne 0) {
                Emit "- [WARN] Stage 3 Local AI audit exited with code ${LASTEXITCODE}: $($aiOut.Trim())"
            } else {
                Emit $aiOut
            }
        } catch {
            Emit "- [WARN] Stage 3 Local AI audit failed (continuing loop): $($_.Exception.Message)"
        } finally {
            $ErrorActionPreference = $prevEap
        }
    }

    $roundsCompleted = $round
    if ($round -lt $effectiveMaxRounds -and (-not $hasTimeLimit -or (Get-Date) -lt $stopAt)) {
        Start-Sleep -Seconds $IntervalSeconds
    }
}

# ==============================================================================
# AGGREGATE SUMMARY & OPTIONAL FINAL STAGE 3 AUDIT
# ==============================================================================
Emit ""
Emit "## Continuous Session Aggregate Summary"
Emit ""
$totalRuns = $allAnalyses.Count
$avgWave = if ($totalRuns -gt 0) { [Math]::Round((($allAnalyses | ForEach-Object { $_.Wave } | Measure-Object -Average).Average), 2) } else { 0 }
$wins = @($allAnalyses | Where-Object { $_.Outcome -eq "VICTORY" }).Count
$losses = @($allAnalyses | Where-Object { $_.Outcome -like "GAME_OVER*" }).Count
$avgNetBAll = if ($totalRuns -gt 0) { [Math]::Round((($allAnalyses | ForEach-Object { $_.AvgNetB } | Measure-Object -Average).Average), 2) } else { 0 }
$avgNetWAll = if ($totalRuns -gt 0) { [Math]::Round((($allAnalyses | ForEach-Object { $_.AvgNetW } | Measure-Object -Average).Average), 2) } else { 0 }

Emit "- **Completed At:** ``$(Get-IsoNow)``"
Emit "- **Rounds:** ``$roundsCompleted`` | **Total Logged Runs:** ``$totalRuns`` | **Wins/Losses:** ``$wins / $losses``"
Emit "- **Avg Wave Reached:** ``$avgWave`` | **Avg Net Ink/Spin:** ``B $avgNetBAll / W $avgNetWAll``"
Emit ""
Emit "### Automated Balance Flags (``$($allFlags.Count)``)"
if ($allFlags.Count -eq 0) {
    Emit "- None — no critical economy/balance anomalies flagged."
} else {
    foreach ($fl in $allFlags) {
        Emit "- [WARN] $fl"
    }
}

if ($WithLocalAI -and (-not $AuditEveryRound) -and $allLogs.Count -gt 0) {
    Emit ""
    Emit "## Stage 3 — Final Local AI Telemetry Balance Audit"
    $lastLog = $allLogs[$allLogs.Count - 1]
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $aiOut = (& powershell -ExecutionPolicy Bypass -File $testerScript -AuditPlaytestLog -PlaytestLogPath $lastLog 2>&1) | Out-String
        if ($LASTEXITCODE -ne 0) {
            Emit "- [WARN] Stage 3 Local AI audit exited with code ${LASTEXITCODE}: $($aiOut.Trim())"
        } else {
            Emit $aiOut
        }
    } catch {
        Emit "- [WARN] Stage 3 Local AI audit failed: $($_.Exception.Message)"
    } finally {
        $ErrorActionPreference = $prevEap
    }
}

if (-not $ReportOutPath -and ($roundsCompleted -gt 1 -or $hasTimeLimit)) {
    $stamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $ReportOutPath = Join-Path $repoRoot "godot\logs\qa_session_$stamp.md"
}
if ($ReportOutPath) {
    $parent = Split-Path -Parent $ReportOutPath
    if ($parent) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
    Set-Content -LiteralPath $ReportOutPath -Value ($lines -join "`n") -Encoding UTF8
    Write-Output ""
    Write-Output "REPORT_SAVED: $ReportOutPath"
}
