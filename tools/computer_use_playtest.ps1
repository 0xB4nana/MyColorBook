param(
    [string]$OutDir = "",
    [int]$Seed = 504,
    [string]$GodotPath = "",
    [string]$Title = "CU Playtest Check",
    [string]$Notes = "Testing feedback redaction: qa.tester@example.com key=sk-testsecret1234567890 path=C:\Users\DemoUser\private.key ip=192.168.1.79"
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$projectDir = Join-Path $repoRoot "godot"

if (-not $OutDir) {
    $OutDir = Join-Path $repoRoot "godot\bug_reports\_cu_shots"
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

Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms

if (-not ([System.Management.Automation.PSTypeName]'Win32CU').Type) {
    Add-Type @"
using System;
using System.Runtime.InteropServices;

public class Win32CU {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }

    [StructLayout(LayoutKind.Sequential)]
    public struct POINT { public int X; public int Y; }

    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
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
    public const byte VK_F9                = 0x78;
}
"@
}

[void][Win32CU]::SetProcessDPIAware()

$bugReportsDir = Join-Path $projectDir "bug_reports"
$existingReports = @()
if (Test-Path -LiteralPath $bugReportsDir) {
    $existingReports = @(Get-ChildItem -LiteralPath $bugReportsDir -Directory -Filter "bug_*" | Select-Object -ExpandProperty FullName)
}

function Get-ClientBounds([IntPtr]$hwnd) {
    $rect = New-Object Win32CU+RECT
    [void][Win32CU]::GetClientRect($hwnd, [ref]$rect)
    $pt = New-Object Win32CU+POINT
    $pt.X = 0; $pt.Y = 0
    [void][Win32CU]::ClientToScreen($hwnd, [ref]$pt)
    return @{
        X = $pt.X
        Y = $pt.Y
        W = ($rect.Right - $rect.Left)
        H = ($rect.Bottom - $rect.Top)
    }
}

function Save-ClientShot([IntPtr]$hwnd, [string]$fileName) {
    $b = Get-ClientBounds $hwnd
    if ($b.W -le 0 -or $b.H -le 0) {
        throw "Invalid client bounds for screenshot: $($b.W)x$($b.H)"
    }
    $bmp = New-Object System.Drawing.Bitmap($b.W, $b.H)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($b.X, $b.Y, 0, 0, (New-Object System.Drawing.Size($b.W, $b.H)))
    $g.Dispose()
    $outPath = Join-Path $OutDir $fileName
    $bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Output "SHOT: $outPath ($($b.W)x$($b.H))"
}

function Click-Norm([IntPtr]$hwnd, [double]$nx, [double]$ny, [int]$waitMs = 450) {
    [void][Win32CU]::SetForegroundWindow($hwnd)
    $b = Get-ClientBounds $hwnd
    $tx = [int]($b.X + $b.W * $nx)
    $ty = [int]($b.Y + $b.H * $ny)
    [void][Win32CU]::SetCursorPos($tx, $ty)
    Start-Sleep -Milliseconds 120
    [Win32CU]::mouse_event([Win32CU]::MOUSEEVENTF_LEFTDOWN, 0, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 60
    [Win32CU]::mouse_event([Win32CU]::MOUSEEVENTF_LEFTUP, 0, 0, 0, [UIntPtr]::Zero)
    Write-Output "CLICK: ($nx, $ny) -> ($tx, $ty)"
    Start-Sleep -Milliseconds $waitMs
}

function Tap-Vk([IntPtr]$hwnd, [byte]$vk, [int]$waitMs = 350) {
    [void][Win32CU]::SetForegroundWindow($hwnd)
    [Win32CU]::keybd_event($vk, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 60
    [Win32CU]::keybd_event($vk, 0, [Win32CU]::KEYEVENTF_KEYUP, [UIntPtr]::Zero)
    Write-Output ("KEY: 0x{0:X2}" -f $vk)
    Start-Sleep -Milliseconds $waitMs
}

function Type-LiteralText([string]$txt) {
    # Use clipboard paste so Windows Vietnamese IME never drops or mangles characters
    Set-Clipboard -Value $txt
    Start-Sleep -Milliseconds 80
    [System.Windows.Forms.SendKeys]::SendWait("^a")
    Start-Sleep -Milliseconds 60
    [System.Windows.Forms.SendKeys]::SendWait("^v")
    Start-Sleep -Milliseconds 180
}

Write-Output "Launching Godot for Computer Use playtest (seed=$Seed)..."
$proc = Start-Process -FilePath $godotGui -ArgumentList @("--path", $projectDir, "--", "--seed=$Seed", "--dev-feedback", "--no-log") -PassThru

try {
    $hwnd = [IntPtr]::Zero
    for ($i = 0; $i -lt 50; $i++) {
        Start-Sleep -Milliseconds 300
        $proc.Refresh()
        if ($proc.HasExited) { throw "Godot exited prematurely with code $($proc.ExitCode)" }
        if ($proc.MainWindowHandle -ne [IntPtr]::Zero -and $proc.MainWindowTitle -like "*Ari*") {
            $hwnd = $proc.MainWindowHandle
            break
        }
    }
    if ($hwnd -eq [IntPtr]::Zero) {
        $hwnd = $proc.MainWindowHandle
    }
    if ($hwnd -eq [IntPtr]::Zero) {
        throw "Could not find Godot main window handle."
    }

    [void][Win32CU]::ShowWindow($hwnd, 9) # SW_RESTORE
    [void][Win32CU]::SetForegroundWindow($hwnd)
    Start-Sleep -Milliseconds 2200

    # Journey 1: Initial PREP state
    Save-ClientShot $hwnd "01_initial_prep.png"

    # Journey 2: Pull Spin lever and wait for reel stop + Symbol Draft
    Click-Norm $hwnd 0.383 0.360 1900
    Save-ClientShot $hwnd "02_after_spin_draft.png"

    # Journey 3: Peek Deck on top of Draft overlay, close it, then pick first symbol card
    Click-Norm $hwnd 0.318 0.218 500
    Save-ClientShot $hwnd "03_deck_over_draft.png"
    # Close Deck dialog (top-right Close button of Deck dialog with anchor_right=0.398)
    Click-Norm $hwnd 0.362 0.086 400
    # Pick first Symbol ribbon card
    Click-Norm $hwnd 0.234 0.370 600
    Save-ClientShot $hwnd "04_after_symbol_pick.png"

    # Journey 4: Open Recipes tab, then open Deck dialog, test Escape key closes Deck cleanly
    Click-Norm $hwnd 0.120 0.635 450
    Save-ClientShot $hwnd "05_recipes_tab.png"
    Click-Norm $hwnd 0.147 0.635 450
    Save-ClientShot $hwnd "06_deck_dialog.png"
    Tap-Vk $hwnd ([Win32CU]::VK_ESCAPE) 450
    Save-ClientShot $hwnd "06b_after_escape_deck.png"

    # Journey 5: Start Wave 1 combat, toggle Fast Forward 2x, Pause, Resume
    Click-Norm $hwnd 0.907 0.871 1700
    Save-ClientShot $hwnd "07_combat_wave1.png"
    Click-Norm $hwnd 0.840 0.069 300
    Click-Norm $hwnd 0.873 0.069 450
    Save-ClientShot $hwnd "08_combat_paused.png"
    Click-Norm $hwnd 0.873 0.069 350

    # Journey 6: Trigger Dev Feedback modal via F9, fill form with synthetic secrets, submit report
    Tap-Vk $hwnd ([Win32CU]::VK_F9) 600
    Save-ClientShot $hwnd "09_dev_feedback_modal.png"

    # Title input is focused when modal opens
    Type-LiteralText $Title
    # Tab to Category (1), Severity (2), Expected (3), Notes (4)
    [System.Windows.Forms.SendKeys]::SendWait("{TAB}{TAB}{TAB}")
    Start-Sleep -Milliseconds 120
    Type-LiteralText "UI should remain responsive with no overlaps"
    [System.Windows.Forms.SendKeys]::SendWait("{TAB}")
    Start-Sleep -Milliseconds 120
    Type-LiteralText $Notes
    # Click "Generate Report & Copy MD" button (calibrated center on 1366x768)
    Click-Norm $hwnd 0.464 0.814 900
    Save-ClientShot $hwnd "10_dev_feedback_saved.png"

    $newReports = @()
    if (Test-Path -LiteralPath $bugReportsDir) {
        $newReports = @(Get-ChildItem -LiteralPath $bugReportsDir -Directory -Filter "bug_*" | Select-Object -ExpandProperty FullName | Where-Object { $existingReports -notcontains $_ })
    }
    if ($newReports.Count -gt 0) {
        Write-Output "NEW_BUG_REPORT: $($newReports[0])"
    } else {
        Write-Output "NEW_BUG_REPORT: (none detected)"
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
