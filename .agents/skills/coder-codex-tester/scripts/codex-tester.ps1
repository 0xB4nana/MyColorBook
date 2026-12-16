[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$SessionName,

    [string]$Message = '',

    [string]$MessageFile = '',

    [ValidateSet('read-only', 'workspace-write')]
    [string]$Sandbox = 'read-only',

    [string]$WorkDir = (Get-Location).Path,

    [string]$Model = '',

    [switch]$Reset,

    [switch]$ForceTranscriptMode,

    [int]$MaxHistoryTurns = 12
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Ensure UTF-8 without BOM for stdin/stdout piping (critical for Vietnamese & JSON).
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[Console]::InputEncoding = $utf8NoBom
[Console]::OutputEncoding = $utf8NoBom
$OutputEncoding = $utf8NoBom

function Write-Utf8File {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Content
    )
    $parentDir = Split-Path -Parent $Path
    if (-not [string]::IsNullOrEmpty($parentDir) -and -not (Test-Path -LiteralPath $parentDir)) {
        New-Item -ItemType Directory -Force -Path $parentDir | Out-Null
    }
    [System.IO.File]::WriteAllText($Path, $Content, $utf8NoBom)
}

function Sanitize-SessionName {
    param([string]$Name)
    $clean = [System.Text.RegularExpressions.Regex]::Replace($Name, '[^a-zA-Z0-9_-]', '-')
    $clean = $clean.Trim('-')
    if ([string]::IsNullOrWhiteSpace($clean)) {
        throw "Invalid -SessionName '$Name'. Provide alphanumeric, '-' or '_' characters."
    }
    return $clean
}

function Get-CoderMessage {
    param(
        [string]$Msg,
        [string]$MsgFile
    )
    if (-not [string]::IsNullOrWhiteSpace($MsgFile)) {
        if (-not (Test-Path -LiteralPath $MsgFile)) {
            throw "MessageFile not found: $MsgFile"
        }
        $fileText = [System.IO.File]::ReadAllText($MsgFile, [System.Text.Encoding]::UTF8)
        if (-not [string]::IsNullOrWhiteSpace($Msg)) {
            return "$Msg`n`n$fileText"
        }
        return $fileText
    }
    if (-not [string]::IsNullOrWhiteSpace($Msg)) {
        return $Msg
    }
    throw 'Either -Message or -MessageFile must be provided.'
}

function Get-CodexHomeFreeBytes {
    $codexHome = $env:CODEX_HOME
    if ([string]::IsNullOrWhiteSpace($codexHome)) {
        $codexHome = Join-Path $env:USERPROFILE '.codex'
    }
    $qualifier = Split-Path -Qualifier $codexHome
    if ([string]::IsNullOrWhiteSpace($qualifier)) {
        return [int64]::MaxValue
    }
    try {
        $drive = New-Object System.IO.DriveInfo($qualifier)
        return [int64]$drive.AvailableFreeSpace
    } catch {
        return [int64]::MaxValue
    }
}

function Get-RoleInstructions {
    param([string]$CurrentSandbox)

    $editRule = 'Sandbox is read-only: do NOT attempt to edit files; focus on inspecting code, running non-mutating checks/tests, finding bugs, and answering/asking questions.'
    if ($CurrentSandbox -eq 'workspace-write') {
        $editRule = 'Sandbox is workspace-write: NEVER modify production source files owned by the Coder. You may only create or update files inside dedicated test directories (e.g. tests/) if needed to reproduce/verify bugs.'
    }

    return @"
You are Codex, acting as an independent QA Tester and Code Reviewer collaborating with Antigravity (the Coder) in the same workspace.

Collaboration Rules:
1. $editRule
2. Verify behavior concretely by reading the relevant files and running checks/tests when applicable.
3. Be specific and skeptical: report exact file paths, reproduction steps or evidence, and concrete suggested fixes.
4. If requirements or design choices are ambiguous, set verdict to "NEEDS_CLARIFICATION" and ask concise, targeted questions in "questions".
5. Only set verdict to "PASS" when your verification succeeds with no remaining critical or major issues.
6. Your final output MUST strictly match the provided JSON output schema.
"@
}

function Build-TranscriptPrompt {
    param(
        [string]$RoleInstructions,
        [array]$History,
        [int]$MaxTurns,
        [int]$CurrentRound,
        [string]$CoderMessage
    )

    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine($RoleInstructions)
    [void]$sb.AppendLine('')

    if ($null -ne $History -and $History.Count -gt 0) {
        $startIndex = 0
        if ($History.Count -gt $MaxTurns) {
            $startIndex = $History.Count - $MaxTurns
        }
        [void]$sb.AppendLine('=== PRIOR CONVERSATION HISTORY ===')
        for ($i = $startIndex; $i -lt $History.Count; $i++) {
            $entry = $History[$i]
            $respJson = $entry.tester_response | ConvertTo-Json -Depth 10 -Compress
            [void]$sb.AppendLine("--- Round $($entry.round) ($($entry.timestamp)) ---")
            [void]$sb.AppendLine("[Coder]:")
            [void]$sb.AppendLine($entry.coder_message)
            [void]$sb.AppendLine("[Tester JSON]:")
            [void]$sb.AppendLine($respJson)
            [void]$sb.AppendLine('')
        }
        [void]$sb.AppendLine('=== END PRIOR HISTORY ===')
        [void]$sb.AppendLine('')
    }

    [void]$sb.AppendLine("=== CURRENT ROUND $CurrentRound ===")
    [void]$sb.AppendLine("[Coder]:")
    [void]$sb.AppendLine($CoderMessage)
    return $sb.ToString()
}

function Invoke-CodexExec {
    param(
        [string[]]$CodexArgs,
        [string]$PromptText,
        [string]$StderrPath,
        [string]$LastOutPath,
        [string]$WorkingDir,
        [switch]$UsePushLocation
    )

    if (Test-Path -LiteralPath $LastOutPath) {
        Remove-Item -LiteralPath $LastOutPath -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path -LiteralPath $StderrPath) {
        Remove-Item -LiteralPath $StderrPath -Force -ErrorAction SilentlyContinue
    }

    $stdoutLines = @()
    $exitCode = 0
    $prevEap = $ErrorActionPreference
    if ($UsePushLocation) {
        Push-Location -LiteralPath $WorkingDir
    }
    try {
        # PowerShell 5.1 converts native stderr lines into terminating NativeCommandError when ErrorActionPreference is Stop.
        $ErrorActionPreference = 'Continue'
        $stdoutRaw = $PromptText | & codex @CodexArgs 2> $StderrPath
        $exitCode = $LASTEXITCODE
        if ($null -ne $stdoutRaw) {
            $stdoutLines = @($stdoutRaw | ForEach-Object { $_.ToString() })
        }
    } finally {
        $ErrorActionPreference = $prevEap
        if ($UsePushLocation) {
            Pop-Location
        }
    }

    $threadId = ''
    $lastAgentMessage = ''
    $diskErrorDetected = $false

    foreach ($line in $stdoutLines) {
        $trimmed = $line.Trim()
        if ([string]::IsNullOrEmpty($trimmed) -or -not $trimmed.StartsWith('{')) {
            continue
        }
        try {
            $evt = $trimmed | ConvertFrom-Json
            if ($evt.type -eq 'thread.started' -and $null -ne $evt.thread_id) {
                $threadId = [string]$evt.thread_id
            } elseif ($evt.type -eq 'item.completed' -and $null -ne $evt.item) {
                if ($evt.item.type -eq 'agent_message' -and $null -ne $evt.item.text) {
                    $lastAgentMessage = [string]$evt.item.text
                } elseif ($evt.item.type -eq 'error' -and $null -ne $evt.item.message) {
                    $errMsg = [string]$evt.item.message
                    if ($errMsg -match 'Failed to save the conversation transcript' -or $errMsg -match 'disk is full' -or $errMsg -match 'not enough space') {
                        $diskErrorDetected = $true
                    }
                }
            }
        } catch {
            # Ignore non-JSON lines safely.
        }
    }

    if ((Test-Path -LiteralPath $StderrPath) -and -not $diskErrorDetected) {
        $stderrText = [System.IO.File]::ReadAllText($StderrPath, [System.Text.Encoding]::UTF8)
        if ($stderrText -match 'database or disk is full' -or $stderrText -match 'not enough space on the disk') {
            $diskErrorDetected = $true
        }
    }

    $responseText = ''
    if (Test-Path -LiteralPath $LastOutPath) {
        $responseText = [System.IO.File]::ReadAllText($LastOutPath, [System.Text.Encoding]::UTF8).Trim()
    }
    if ([string]::IsNullOrWhiteSpace($responseText) -and -not [string]::IsNullOrWhiteSpace($lastAgentMessage)) {
        $responseText = $lastAgentMessage.Trim()
    }

    return [PSCustomObject]@{
        ExitCode          = $exitCode
        ThreadId          = $threadId
        ResponseText      = $responseText
        DiskErrorDetected = $diskErrorDetected
    }
}

function Append-MarkdownRound {
    param(
        [string]$MdPath,
        [string]$SessionNameClean,
        [int]$Round,
        [string]$Mode,
        [string]$Timestamp,
        [string]$CoderMessage,
        [object]$TesterObj
    )

    if (-not (Test-Path -LiteralPath $MdPath)) {
        $header = "# QA Session: $SessionNameClean`n`n"
        Write-Utf8File -Path $MdPath -Content $header
    }

    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine("## Round $Round ($Timestamp) · Mode: ``$Mode``")
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('### Coder (Antigravity)')
    [void]$sb.AppendLine($CoderMessage)
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine("### Tester (Codex) — Verdict: ``$($TesterObj.verdict)``")
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine("**Summary:** $($TesterObj.summary)")
    [void]$sb.AppendLine('')

    $issues = @($TesterObj.issues)
    if ($issues.Count -gt 0) {
        [void]$sb.AppendLine('**Issues:**')
        foreach ($iss in $issues) {
            [void]$sb.AppendLine("- **[$($iss.severity)]** ``$($iss.file)``: $($iss.description)")
            [void]$sb.AppendLine("  - Evidence: $($iss.repro_or_evidence)")
            [void]$sb.AppendLine("  - Suggested fix: $($iss.suggested_fix)")
        }
        [void]$sb.AppendLine('')
    }

    $questions = @($TesterObj.questions)
    if ($questions.Count -gt 0) {
        [void]$sb.AppendLine('**Questions for Coder:**')
        foreach ($q in $questions) {
            [void]$sb.AppendLine("- $q")
        }
        [void]$sb.AppendLine('')
    }

    $testsRun = @($TesterObj.tests_run)
    if ($testsRun.Count -gt 0) {
        [void]$sb.AppendLine('**Tests Run:**')
        foreach ($t in $testsRun) {
            [void]$sb.AppendLine("- ``$($t.command)`` → **$($t.result)** ($($t.notes))")
        }
        [void]$sb.AppendLine('')
    }

    [void]$sb.AppendLine("**Next action for Coder:** $($TesterObj.next_action_for_coder)")
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('---')
    [void]$sb.AppendLine('')

    $existing = [System.IO.File]::ReadAllText($MdPath, [System.Text.Encoding]::UTF8)
    Write-Utf8File -Path $MdPath -Content ($existing + $sb.ToString())
}

# --- Main ---

$resolvedWorkDir = (Resolve-Path -LiteralPath $WorkDir).Path
$cleanSession = Sanitize-SessionName -Name $SessionName
$coderMessage = Get-CoderMessage -Msg $Message -MsgFile $MessageFile

$skillRoot = Split-Path -Parent $PSScriptRoot
$schemaPath = Join-Path (Join-Path $skillRoot 'resources') 'tester-response.schema.json'
if (-not (Test-Path -LiteralPath $schemaPath)) {
    throw "Schema file missing: $schemaPath"
}

$qaRoot = Join-Path $resolvedWorkDir '.codex-qa'
$sessionsDir = Join-Path $qaRoot 'sessions'
$tmpDir = Join-Path $qaRoot 'tmp'
New-Item -ItemType Directory -Force -Path $sessionsDir | Out-Null
New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null

$statePath = Join-Path $sessionsDir "$cleanSession.json"
$mdPath = Join-Path $sessionsDir "$cleanSession.md"
$stderrPath = Join-Path $tmpDir "${cleanSession}_stderr.log"
$lastOutPath = Join-Path $tmpDir "${cleanSession}_last.json"

if ($Reset) {
    if (Test-Path -LiteralPath $statePath) { Remove-Item -LiteralPath $statePath -Force }
    if (Test-Path -LiteralPath $mdPath) { Remove-Item -LiteralPath $mdPath -Force }
}

$freeBytes = Get-CodexHomeFreeBytes
$minFreeBytes = [int64]104857600 # 100 MiB
$lowDiskWarning = ($freeBytes -lt $minFreeBytes)

$state = $null
if (Test-Path -LiteralPath $statePath) {
    $rawState = [System.IO.File]::ReadAllText($statePath, [System.Text.Encoding]::UTF8)
    $state = $rawState | ConvertFrom-Json
} else {
    $state = [PSCustomObject]@{
        session_name = $cleanSession
        mode         = 'native_resume'
        thread_id    = ''
        round        = 0
        sandbox      = $Sandbox
        history      = @()
    }
}

$historyList = New-Object System.Collections.ArrayList
if ($null -ne $state.history) {
    foreach ($h in @($state.history)) {
        [void]$historyList.Add($h)
    }
}

$nextRound = [int]$state.round + 1
$roleInstructions = Get-RoleInstructions -CurrentSandbox $Sandbox

$useTranscriptMode = $false
if ($ForceTranscriptMode -or $lowDiskWarning -or $state.mode -eq 'transcript_fallback') {
    $useTranscriptMode = $true
}

$selectedMode = 'native_resume'
if ($useTranscriptMode) {
    $selectedMode = 'transcript_fallback'
}

$execResult = $null

if (-not $useTranscriptMode) {
    if ([string]::IsNullOrWhiteSpace($state.thread_id)) {
        $initialPrompt = Build-TranscriptPrompt -RoleInstructions $roleInstructions -History @() -MaxTurns $MaxHistoryTurns -CurrentRound $nextRound -CoderMessage $coderMessage
        $cmdArgs = @(
            'exec',
            '--skip-git-repo-check',
            '-s', $Sandbox,
            '-C', $resolvedWorkDir,
            '--output-schema', $schemaPath,
            '--json',
            '-o', $lastOutPath
        )
        if (-not [string]::IsNullOrWhiteSpace($Model)) {
            $cmdArgs += @('-m', $Model)
        }
        $cmdArgs += '-'

        $execResult = Invoke-CodexExec -CodexArgs $cmdArgs -PromptText $initialPrompt -StderrPath $stderrPath -LastOutPath $lastOutPath -WorkingDir $resolvedWorkDir
        if (-not [string]::IsNullOrWhiteSpace($execResult.ThreadId)) {
            $state.thread_id = $execResult.ThreadId
        }
        if ($execResult.DiskErrorDetected) {
            $selectedMode = 'transcript_fallback'
            $lowDiskWarning = $true
        }
    } else {
        $resumePrompt = "=== ROUND $nextRound ===`n[Coder]:`n$coderMessage"
        $resumeArgs = @(
            'exec',
            'resume',
            $state.thread_id,
            '--skip-git-repo-check',
            '--output-schema', $schemaPath,
            '--json',
            '-o', $lastOutPath
        )
        if (-not [string]::IsNullOrWhiteSpace($Model)) {
            $resumeArgs += @('-m', $Model)
        }
        $resumeArgs += '-'

        $execResult = Invoke-CodexExec -CodexArgs $resumeArgs -PromptText $resumePrompt -StderrPath $stderrPath -LastOutPath $lastOutPath -WorkingDir $resolvedWorkDir -UsePushLocation
        if ($execResult.ExitCode -ne 0 -or [string]::IsNullOrWhiteSpace($execResult.ResponseText)) {
            # Fallback automatically to ephemeral transcript replay if native resume failed.
            $useTranscriptMode = $true
            $selectedMode = 'transcript_fallback'
        }
    }
}

if ($useTranscriptMode) {
    $fullPrompt = Build-TranscriptPrompt -RoleInstructions $roleInstructions -History $historyList.ToArray() -MaxTurns $MaxHistoryTurns -CurrentRound $nextRound -CoderMessage $coderMessage
    $ephemeralArgs = @(
        'exec',
        '--ephemeral',
        '--skip-git-repo-check',
        '-s', $Sandbox,
        '-C', $resolvedWorkDir,
        '--output-schema', $schemaPath,
        '--json',
        '-o', $lastOutPath
    )
    if (-not [string]::IsNullOrWhiteSpace($Model)) {
        $ephemeralArgs += @('-m', $Model)
    }
    $ephemeralArgs += '-'

    $execResult = Invoke-CodexExec -CodexArgs $ephemeralArgs -PromptText $fullPrompt -StderrPath $stderrPath -LastOutPath $lastOutPath -WorkingDir $resolvedWorkDir
    if (-not [string]::IsNullOrWhiteSpace($execResult.ThreadId)) {
        $state.thread_id = $execResult.ThreadId
    }
}

if ($null -eq $execResult -or $execResult.ExitCode -ne 0 -or [string]::IsNullOrWhiteSpace($execResult.ResponseText)) {
    $stderrSnippet = ''
    if (Test-Path -LiteralPath $stderrPath) {
        $stderrSnippet = [System.IO.File]::ReadAllText($stderrPath, [System.Text.Encoding]::UTF8)
    }
    throw "Codex execution failed (exit=$($execResult.ExitCode)). Stderr: $stderrSnippet"
}

$testerObj = $null
try {
    $testerObj = $execResult.ResponseText | ConvertFrom-Json
} catch {
    throw "Codex output was not valid JSON matching schema. Raw output: $($execResult.ResponseText)"
}

$timestamp = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss zzz')
$newEntry = [PSCustomObject]@{
    round           = $nextRound
    timestamp       = $timestamp
    coder_message   = $coderMessage
    tester_response = $testerObj
}
[void]$historyList.Add($newEntry)

$state.mode = $selectedMode
$state.round = $nextRound
$state.sandbox = $Sandbox
$state.history = $historyList.ToArray()

$stateJson = $state | ConvertTo-Json -Depth 10
Write-Utf8File -Path $statePath -Content $stateJson

Append-MarkdownRound -MdPath $mdPath -SessionNameClean $cleanSession -Round $nextRound -Mode $selectedMode -Timestamp $timestamp -CoderMessage $coderMessage -TesterObj $testerObj

$outputObj = [PSCustomObject]@{
    session_name     = $cleanSession
    round            = $nextRound
    mode             = $selectedMode
    thread_id        = $state.thread_id
    low_disk_warning = $lowDiskWarning
    transcript_md    = $mdPath
    tester_response  = $testerObj
}

$outputObj | ConvertTo-Json -Depth 10
