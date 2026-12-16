---
name: coder-codex-tester
description: >-
  Pair Antigravity (Coder) with OpenAI Codex CLI (Tester/Reviewer) in a multi-turn
  automated QA loop within the same workspace. Use whenever the user asks Antigravity
  to write code and have Codex test, review, verify, or debate fixes back-and-forth
  (e.g., "codex làm tester", "test với codex", "coder vs tester").
---

# Coder (Antigravity) ↔ Tester (Codex CLI) Workflow

Use this skill when Antigravity acts as the **Coder** and `codex` CLI acts as the **Tester / Code Reviewer**, exchanging multi-turn feedback automatically until tests pass or a round cap is reached.

## Roles & File Boundaries

- **Coder (Antigravity):** Owns all production code, architecture decisions, and bug fixes.
- **Tester (Codex CLI):** Inspects code, runs tests/checks, reports structured bugs, and asks clarifying questions.
  - Default to `-Sandbox read-only` so Codex cannot accidentally overwrite production edits.
  - Only use `-Sandbox workspace-write` when the user explicitly wants Codex to write or update test files, and clearly instruct Codex in `-Message` to only edit inside test directories (e.g., `tests/`).

## Automated QA Loop (Max 5 Rounds)

1. **Implement / Update Code:** Complete your coding changes first and pick a short descriptive `-SessionName` (e.g., `inventory-fix`, `asset-norm`).
2. **Send Round 1 to Codex:** Run [codex-tester.ps1](./scripts/codex-tester.ps1) with `-Reset` (if starting fresh), `-WorkDir`, `-Sandbox`, and a clear `-Message` explaining:
   - What files changed and what behavior is expected.
   - Specific checks, commands, or edge cases Codex should verify.
3. **Inspect Structured Response:** The script prints JSON with `tester_response` matching [tester-response.schema.json](./resources/tester-response.schema.json):
   - **`verdict == "PASS"`:** Stop the loop and present the final summary + clickable link to `transcript_md`.
   - **`verdict == "FAIL"` or `"NEEDS_CLARIFICATION"`:**
     - Fix the reported `issues` in the workspace and/or prepare answers to `questions`.
     - Call `codex-tester.ps1` again with the **exact same `-SessionName`** (without `-Reset`) explaining what you fixed and answering Codex's questions.
4. **Round Cap:** Run at most **5 rounds** per task. If round 5 still does not return `PASS`, stop and escalate the remaining `issues`, `questions`, and `transcript_md` path to the user.

## Commands (Windows PowerShell)

**Round 1 (new session):**

```powershell
powershell -ExecutionPolicy Bypass -File "<workspace>\.agents\skills\coder-codex-tester\scripts\codex-tester.ps1" `
  -SessionName "feature-x" `
  -WorkDir "<workspace>" `
  -Sandbox read-only `
  -Reset `
  -Message "Implemented X in src/... Please inspect and run tests for edge cases A and B."
```

**Round 2+ (replying in the same conversation):**

```powershell
powershell -ExecutionPolicy Bypass -File "<workspace>\.agents\skills\coder-codex-tester\scripts\codex-tester.ps1" `
  -SessionName "feature-x" `
  -WorkDir "<workspace>" `
  -Sandbox read-only `
  -Message "Fixed issue #1 in src/... and answered your question: we use UTF-8 without BOM. Please re-verify."
```

**Long messages from file (avoids shell escaping issues):**

```powershell
powershell -ExecutionPolicy Bypass -File "<workspace>\.agents\skills\coder-codex-tester\scripts\codex-tester.ps1" `
  -SessionName "feature-x" `
  -WorkDir "<workspace>" `
  -MessageFile "<workspace>\.codex-qa\tmp\round2_msg.txt"
```

## Persistence & Environment Notes

- **Non-Git Workspaces:** The script automatically passes `--skip-git-repo-check`.
- **Dual Persistence Modes:**
  - `native_resume`: Uses `codex exec` + `codex exec resume <thread_id>` when `CODEX_HOME` has sufficient free disk space (`>= 100 MiB`).
  - `transcript_fallback`: Automatically activates `--ephemeral` and replays prior rounds from `<WorkDir>\.codex-qa\sessions\<SessionName>.json` when `CODEX_HOME` disk space is low (`< 100 MiB`) or native persistence errors occur.
- **Full Audit Log:** Every round is saved in `<WorkDir>\.codex-qa\sessions\<SessionName>.md`.
