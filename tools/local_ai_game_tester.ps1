param(
    [string]$InspectBundle = "",
    [string]$Screenshot = "",
    [switch]$AuditPlaytestLog,
    [string]$PlaytestLogPath = "",
    [string]$Prompt = "",
    [string]$BaseUrl = $(if ($env:LOCAL_AI_BASE_URL) { $env:LOCAL_AI_BASE_URL } else { "http://192.168.1.79:8080" }),
    [string]$Model = $(if ($env:LOCAL_AI_MODEL) { $env:LOCAL_AI_MODEL } else { "qwen4-35b-a3b-ud-q4_k_xl" }),
    [int]$MaxTokens = 1400,
    [double]$Temperature = 0.2,
    [string]$OutputPath = ""
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot

$apiKey = if ($env:LOCAL_AI_API_KEY) { $env:LOCAL_AI_API_KEY } elseif ($env:STRATA_API_KEY) { $env:STRATA_API_KEY } else { "" }
$headers = @{ "Content-Type" = "application/json" }
if ($apiKey) {
    $headers["Authorization"] = "Bearer $apiKey"
}

function Invoke-LocalAI([array]$Messages) {
    $endpoint = ($BaseUrl.TrimEnd("/")) + "/v1/chat/completions"
    $bodyObj = @{
        model = $Model
        messages = $Messages
        temperature = $Temperature
        max_tokens = $MaxTokens
    }
    $bodyJson = $bodyObj | ConvertTo-Json -Depth 12
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($bodyJson)
    $resp = Invoke-RestMethod -Uri $endpoint -Method Post -Headers $headers -Body $bytes -TimeoutSec 180
    $content = $resp.choices[0].message.content
    if ($content -is [array]) {
        return ($content | ForEach-Object { $_.text }) -join "`n"
    }
    return [string]$content
}

function Convert-FileToDataUri([string]$filePath) {
    if (-not (Test-Path -LiteralPath $filePath -PathType Leaf)) {
        throw "Screenshot not found: $filePath"
    }
    $raw = [System.IO.File]::ReadAllBytes($filePath)
    $b64 = [System.Convert]::ToBase64String($raw)
    $ext = [System.IO.Path]::GetExtension($filePath).ToLowerInvariant()
    $mime = if ($ext -eq ".jpg" -or $ext -eq ".jpeg") { "image/jpeg" } else { "image/png" }
    return "data:$mime;base64,$b64"
}

$resultText = ""

if ($InspectBundle -or $Screenshot) {
    $shotFile = $Screenshot
    $bundleContext = ""
    if ($InspectBundle) {
        if (-not (Test-Path -LiteralPath $InspectBundle -PathType Container)) {
            throw "Bug report bundle folder not found: $InspectBundle"
        }
        if (-not $shotFile) {
            $candShot = Join-Path $InspectBundle "screenshot.png"
            if (Test-Path -LiteralPath $candShot -PathType Leaf) {
                $shotFile = $candShot
            }
        }
        $mdPath = Join-Path $InspectBundle "bug_report.md"
        if (Test-Path -LiteralPath $mdPath -PathType Leaf) {
            $mdTxt = Get-Content -LiteralPath $mdPath -Raw -Encoding UTF8
            if ($mdTxt.Length -gt 24000) {
                $mdTxt = $mdTxt.Substring(0, 24000) + "`n... [truncated]"
            }
            $bundleContext += "`n### bug_report.md`n$mdTxt"
        }
    }

    $taskPrompt = if ($Prompt) {
        $Prompt
    } else {
        "You are an expert QA tester reviewing a Godot 4.8 2D/3D storybook tower-defense game (Ari & Nami: Storybook Color Defense). Inspect the screenshot (and bug report context if attached). Report in concise markdown: (1) Visual/layout bugs (clipping, overlaps, dark/low-contrast controls, missing icons), (2) Gameplay/state anomalies visible, (3) Clarity & completeness of reproduction steps, (4) Actionable severity-ranked fixes (P0/P1/P2)."
    }

    $userContent = @(@{ type = "text"; text = ($taskPrompt + $bundleContext) })
    if ($shotFile) {
        $dataUri = Convert-FileToDataUri $shotFile
        $userContent += @{
            type = "image_url"
            image_url = @{ url = $dataUri }
        }
    }

    $messages = @(
        @{ role = "system"; content = "You are a precise, evidence-driven game QA engineer. Only report issues directly visible in the screenshot or stated in the attached report." },
        @{ role = "user"; content = $userContent }
    )
    $resultText = Invoke-LocalAI $messages
}
elseif ($AuditPlaytestLog) {
    $logsDir = Join-Path $repoRoot "godot\logs"
    $logFile = $PlaytestLogPath
    if (-not $logFile) {
        $ptr = Join-Path $logsDir "latest_path.txt"
        if (Test-Path -LiteralPath $ptr -PathType Leaf) {
            $cand = (Get-Content -LiteralPath $ptr -Raw -Encoding UTF8).Trim()
            if (Test-Path -LiteralPath $cand -PathType Leaf) { $logFile = $cand }
        }
    }
    if (-not $logFile) {
        $newest = Get-ChildItem -LiteralPath $logsDir -Filter "playtest_*.jsonl" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($newest) { $logFile = $newest.FullName }
    }
    if (-not $logFile -or -not (Test-Path -LiteralPath $logFile -PathType Leaf)) {
        throw "No playtest JSONL log found in $logsDir"
    }

    $rawLines = Get-Content -LiteralPath $logFile -Encoding UTF8
    $sampleTxt = ($rawLines | Select-Object -First 250) -join "`n"
    if ($sampleTxt.Length -gt 28000) {
        $sampleTxt = $sampleTxt.Substring(0, 28000) + "`n... [truncated]"
    }

    $taskPrompt = if ($Prompt) {
        $Prompt
    } else {
        "Analyze this playtest telemetry JSONL from Ari & Nami: Storybook Color Defense ($($rawLines.Count) events total). Report: (1) Economy & ink flow (Black/White/R/Y/B + mixed), (2) Pacing & spin-to-wave rhythm, (3) Notable spikes, deadlocks, or errors, (4) Top 3 concrete balance/UX recommendations."
    }

    $messages = @(
        @{ role = "system"; content = "You are a game balance & telemetry QA analyst. Cite exact event numbers and metrics from the JSONL." },
        @{ role = "user"; content = "$taskPrompt`n`nFile: $(Split-Path -Leaf $logFile) ($($rawLines.Count) lines)`n``````jsonl`n$sampleTxt`n``````" }
    )
    $resultText = Invoke-LocalAI $messages
}
else {
    Write-Output "Usage:"
    Write-Output "  Vision QA (bundle):   .\tools\local_ai_game_tester.ps1 -InspectBundle godot\bug_reports\bug_..."
    Write-Output "  Vision QA (image):    .\tools\local_ai_game_tester.ps1 -Screenshot path\to\shot.png"
    Write-Output "  Telemetry Balance QA: .\tools\local_ai_game_tester.ps1 -AuditPlaytestLog [-PlaytestLogPath path.jsonl]"
    Write-Output "Env vars: LOCAL_AI_BASE_URL, LOCAL_AI_MODEL, LOCAL_AI_API_KEY (or STRATA_API_KEY)"
    exit 0
}

if ($OutputPath) {
    $parent = Split-Path -Parent $OutputPath
    if ($parent) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
    Set-Content -LiteralPath $OutputPath -Value $resultText -Encoding UTF8
    Write-Output "Saved Local AI QA report to: $OutputPath"
}
Write-Output $resultText
