param(
    [int]$Seed = 504,
    [int]$MaxSteps = 25,
    [int]$StepDelayMs = 1400,
    [string]$OutDir = "",
    [string]$GodotPath = "",
    [string]$BaseUrl = $(if ($env:LOCAL_AI_BASE_URL) { $env:LOCAL_AI_BASE_URL } else { "http://192.168.1.79:8080" }),
    [string]$Model = $(if ($env:LOCAL_AI_MODEL) { $env:LOCAL_AI_MODEL } else { "qwen4-35b-a3b-ud-q4_k_xl" }),
    [int]$MaxTokens = 1024,
    [double]$Temperature = 0.2,
    [switch]$FallbackOnAiError
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$projectDir = Join-Path $repoRoot "godot"
$logsDir = Join-Path $projectDir "logs"

if (-not $OutDir) {
    $stamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $OutDir = Join-Path $projectDir "bug_reports\_vision_ai_$stamp"
}
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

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
    if (-not $guiItem) { throw "Godot executable not found in folder: $GodotPath" }
    $godotGui = $guiItem.FullName
} else {
    $godotGui = $GodotPath
}
if (-not (Test-Path -LiteralPath $godotGui -PathType Leaf)) {
    throw "Godot executable not found: $godotGui"
}

$apiKey = if ($env:LOCAL_AI_API_KEY) { $env:LOCAL_AI_API_KEY } elseif ($env:STRATA_API_KEY) { $env:STRATA_API_KEY } else { "" }
$headers = @{ "Content-Type" = "application/json" }
if ($apiKey) {
    $headers["Authorization"] = "Bearer $apiKey"
}

Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms

if (-not ([System.Management.Automation.PSTypeName]'Win32VisionAI').Type) {
    Add-Type @"
using System;
using System.Runtime.InteropServices;

public class Win32VisionAI {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }

    [StructLayout(LayoutKind.Sequential)]
    public struct POINT { public int X; public int Y; }

    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr hWnd, out RECT lpRect);
    [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr hWnd, ref POINT lpPoint);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
    [DllImport("user32.dll")] public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint dwData, UIntPtr dwExtraInfo);
    [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr dwExtraInfo);

    public const uint MOUSEEVENTF_LEFTDOWN = 0x0002;
    public const uint MOUSEEVENTF_LEFTUP   = 0x0004;
    public const uint KEYEVENTF_KEYUP      = 0x0002;
    public const byte VK_ESCAPE            = 0x1B;
}
"@
}

[void][Win32VisionAI]::SetProcessDPIAware()

function Get-ClientBounds([IntPtr]$hwnd) {
    $rect = New-Object Win32VisionAI+RECT
    [void][Win32VisionAI]::GetClientRect($hwnd, [ref]$rect)
    $pt = New-Object Win32VisionAI+POINT
    $pt.X = 0; $pt.Y = 0
    [void][Win32VisionAI]::ClientToScreen($hwnd, [ref]$pt)
    return @{ X = $pt.X; Y = $pt.Y; W = ($rect.Right - $rect.Left); H = ($rect.Bottom - $rect.Top) }
}

function Focus-GodotWindow([IntPtr]$hwnd) {
    [void][Win32VisionAI]::ShowWindow($hwnd, 9)
    [void][Win32VisionAI]::BringWindowToTop($hwnd)
    [void][Win32VisionAI]::SetForegroundWindow($hwnd)
    Start-Sleep -Milliseconds 180
}

function Save-Shot([IntPtr]$hwnd, [string]$fileName) {
    Focus-GodotWindow $hwnd
    $b = Get-ClientBounds $hwnd
    if ($b.W -le 0 -or $b.H -le 0) { throw "Invalid client bounds: $($b.W)x$($b.H)" }
    $bmp = New-Object System.Drawing.Bitmap($b.W, $b.H)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($b.X, $b.Y, 0, 0, (New-Object System.Drawing.Size($b.W, $b.H)))
    $g.Dispose()
    $path = Join-Path $OutDir $fileName
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    return $path
}

function Click-Norm([IntPtr]$hwnd, [double]$nx, [double]$ny) {
    Focus-GodotWindow $hwnd
    $b = Get-ClientBounds $hwnd
    $cx = [int]($b.X + $b.W * [Math]::Max(0.01, [Math]::Min(0.99, $nx)))
    $cy = [int]($b.Y + $b.H * [Math]::Max(0.01, [Math]::Min(0.99, $ny)))
    [void][Win32VisionAI]::SetCursorPos($cx, $cy)
    Start-Sleep -Milliseconds 100
    [Win32VisionAI]::mouse_event([Win32VisionAI]::MOUSEEVENTF_LEFTDOWN, 0, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 60
    [Win32VisionAI]::mouse_event([Win32VisionAI]::MOUSEEVENTF_LEFTUP, 0, 0, 0, [UIntPtr]::Zero)
}

function Tap-Escape([IntPtr]$hwnd) {
    Focus-GodotWindow $hwnd
    [Win32VisionAI]::keybd_event([Win32VisionAI]::VK_ESCAPE, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 60
    [Win32VisionAI]::keybd_event([Win32VisionAI]::VK_ESCAPE, 0, [Win32VisionAI]::KEYEVENTF_KEYUP, [UIntPtr]::Zero)
}

function Ask-VisionAI([string]$shotPath, [string]$recentLogTail, [int]$stepNum) {
    $raw = [System.IO.File]::ReadAllBytes($shotPath)
    $dataUri = "data:image/png;base64," + [System.Convert]::ToBase64String($raw)

    $coordMap = @'
Normalized UI controls (nx, ny in 0..1):
- Spin Lever (pull to spin 4x5 board): (0.383, 0.360)
- Draft Card 1 / 2 / 3: (0.234, 0.370), (0.234, 0.545), (0.234, 0.715)
- Draft Skip button: (0.234, 0.815)
- Draft Deck Peek button: (0.318, 0.218)
- Deck Dialog Close button: (0.362, 0.086)
- Recipes arcade button: (0.120, 0.635)
- Deck arcade button: (0.147, 0.635)
- Start Wave / Tax / Shop Continue CTA: (0.907, 0.871)
- Wall Repair button: (0.835, 0.871)
- Fast Forward (2x): (0.840, 0.069)
- Pause / Resume: (0.873, 0.069)
- Replay (new run): (0.916, 0.069)
'@

    $prompt = "Step $stepNum. Look at the game screenshot and play Ari & Nami: Storybook Color Defense. Recent telemetry events:`n$recentLogTail`n`n$coordMap`n`nRespond ONLY with compact JSON: {""action"":""click""|""escape""|""wait""|""stop"",""nx"":0.383,""ny"":0.360,""label"":""Spin Lever"",""reason"":""short"",""visual_issues"":[""any clipping/bug or empty""]}"

    $bodyObj = @{
        model = $Model
        temperature = $Temperature
        max_tokens = $MaxTokens
        messages = @(
            @{ role = "system"; content = "You are a multimodal game QA player. Inspect the screenshot carefully, report any visual bugs, and choose the single best next UI action. Output strict JSON only." },
            @{ role = "user"; content = @(
                @{ type = "text"; text = $prompt },
                @{ type = "image_url"; image_url = @{ url = $dataUri } }
            ) }
        )
    }
    $bytes = [System.Text.Encoding]::UTF8.GetBytes(($bodyObj | ConvertTo-Json -Depth 12))
    $endpoint = ($BaseUrl.TrimEnd("/")) + "/v1/chat/completions"
    $resp = Invoke-RestMethod -Uri $endpoint -Method Post -Headers $headers -Body $bytes -TimeoutSec 90
    $content = [string]$resp.choices[0].message.content
    $i0 = $content.IndexOf("{")
    $i1 = $content.LastIndexOf("}")
    if ($i0 -ge 0 -and $i1 -gt $i0) {
        $jsonStr = $content.Substring($i0, $i1 - $i0 + 1)
        return ($jsonStr | ConvertFrom-Json)
    }
    throw "Vision AI did not return JSON: $content"
}

function Get-FallbackAction([int]$stepNum) {
    switch ($stepNum) {
        1 { return [pscustomobject]@{ action = "click"; nx = 0.383; ny = 0.360; label = "Spin Lever (fallback)"; reason = "scripted fallback"; visual_issues = @() } }
        2 { return [pscustomobject]@{ action = "click"; nx = 0.234; ny = 0.370; label = "Pick Draft Card 1 (fallback)"; reason = "scripted fallback"; visual_issues = @() } }
        default { return [pscustomobject]@{ action = "click"; nx = 0.907; ny = 0.871; label = "Start Wave CTA (fallback)"; reason = "scripted fallback"; visual_issues = @() } }
    }
}

$existingLogs = @()
if (Test-Path -LiteralPath $logsDir) {
    $existingLogs = @(Get-ChildItem -LiteralPath $logsDir -Filter "playtest_*.jsonl" | Select-Object -ExpandProperty FullName)
}

$reportLines = New-Object System.Collections.Generic.List[string]
$reportLines.Add("# Local AI Vision Playtest Session")
$reportLines.Add("")
$reportLines.Add("- **Started At:** ``$((Get-Date).ToString('yyyy-MM-ddTHH:mm:sszzz'))``")
$reportLines.Add("- **Seed:** ``$Seed`` | **MaxSteps:** ``$MaxSteps`` | **Model:** ``$Model`` | **API Key Configured:** ``$([bool]$apiKey)``")
$reportLines.Add("")
$reportLines.Add("| Step | Action | Target | Reason | Visual Issues | Screenshot |")
$reportLines.Add("| ---: | :--- | :--- | :--- | :--- | :--- |")

$activeLog = ""
$proc = $null
try {
    Write-Output "Launching Godot GUI for Local AI Vision playtest (seed=$Seed, telemetry ON)..."
    $proc = Start-Process -FilePath $godotGui -ArgumentList @("--path", $projectDir, "--", "--seed=$Seed", "--dev-feedback") -PassThru

    $hwnd = [IntPtr]::Zero
    for ($i = 0; $i -lt 50; $i++) {
        Start-Sleep -Milliseconds 300
        $proc.Refresh()
        if ($proc.HasExited) { throw "Godot exited early with code $($proc.ExitCode)" }
        if ($proc.MainWindowHandle -ne [IntPtr]::Zero -and $proc.MainWindowTitle -like "*Ari*") {
            $hwnd = $proc.MainWindowHandle
            break
        }
    }
    if ($hwnd -eq [IntPtr]::Zero) { $hwnd = $proc.MainWindowHandle }
    if ($hwnd -eq [IntPtr]::Zero) { throw "Could not locate Godot window handle." }

    Focus-GodotWindow $hwnd
    # Gentle focus click on blank top-left parchment margin (outside buttons/controls)
    Click-Norm $hwnd 0.560 0.068
    Start-Sleep -Milliseconds 1600

    $newLogs = @(Get-ChildItem -LiteralPath $logsDir -Filter "playtest_*.jsonl" -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName | Where-Object { $existingLogs -notcontains $_ })
    if ($newLogs.Count -gt 0) {
        $activeLog = $newLogs[$newLogs.Count - 1]
    }

    for ($step = 1; $step -le $MaxSteps; $step++) {
        $shotName = ("step_{0:D3}.png" -f $step)
        $shotPath = Save-Shot $hwnd $shotName

        $tailTxt = "(no log yet)"
        $runEnded = $false
        if ($activeLog -and (Test-Path -LiteralPath $activeLog -PathType Leaf)) {
            $tailLines = @(Get-Content -LiteralPath $activeLog -Tail 5 -Encoding UTF8)
            $tailTxt = $tailLines -join "`n"
            if ($tailTxt -match '"ev":"run_end"') {
                $runEnded = $true
            }
        }
        if ($runEnded) {
            Write-Output "Run ended detected in telemetry log at step $step."
            $reportLines.Add("| $step | ``stop`` | run_end | Game ended cleanly | none | ``$shotName`` |")
            break
        }

        $decision = $null
        $aiErr = ""
        try {
            if (-not $apiKey -and $FallbackOnAiError) {
                throw "LOCAL_AI_API_KEY not set"
            }
            $decision = Ask-VisionAI $shotPath $tailTxt $step
        } catch {
            $aiErr = $_.Exception.Message
            Write-Warning "Step $step Vision AI error: $aiErr"
            if ($FallbackOnAiError) {
                $decision = Get-FallbackAction $step
            } else {
                $reportLines.Add("| $step | ``error`` | - | $aiErr | - | ``$shotName`` |")
                break
            }
        }

        $act = [string]$decision.action
        $lbl = [string]$decision.label
        $rsn = [string]$decision.reason
        $issues = if ($decision.visual_issues) { (@($decision.visual_issues) -join "; ") } else { "" }
        Write-Output "VISION STEP ${step}: $act -> $lbl ($rsn)"
        $reportLines.Add("| $step | ``$act`` | $lbl | $rsn | $issues | ``$shotName`` |")

        if ($act -eq "click") {
            Click-Norm $hwnd ([double]$decision.nx) ([double]$decision.ny)
        } elseif ($act -eq "escape") {
            Tap-Escape $hwnd
        } elseif ($act -eq "stop") {
            break
        }
        Start-Sleep -Milliseconds $StepDelayMs
    }
}
finally {
    if ($proc -and -not $proc.HasExited) {
        try { [void]$proc.CloseMainWindow() } catch {}
        Start-Sleep -Milliseconds 800
        if (-not $proc.HasExited) {
            try { Stop-Process -Id $proc.Id -Force } catch {}
        }
    }
}

$reportPath = Join-Path $OutDir "vision_session_log.md"
Set-Content -LiteralPath $reportPath -Value ($reportLines -join "`n") -Encoding UTF8

if ($activeLog) {
    Write-Output "PLAYGAME_LOG: $activeLog"
}
Write-Output "VISION_REPORT: $reportPath"
