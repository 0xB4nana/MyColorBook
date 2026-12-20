# HANDOFF — Ari & Nami: Storybook Color Defense

> **Latest Snapshot:** [`HANDOFF_20261220_071928.md`](docs/handoffs/HANDOFF_20261220_071928.md)  
> **Testing Guide:** [`docs/TESTING_GUIDE.md`](docs/TESTING_GUIDE.md)  
> **Updated At:** `2026-12-20T07:19:28+07:00`  
> **Git HEAD:** `a514228` | **Engine:** Godot `4.8-stable` (`godot/`)  
> **Convention:** Every new handoff saves an immutable timestamped snapshot under `docs/handoffs/HANDOFF_YYYYMMDD_HHMMSS.md` and appends a row to the table below.

---

## Handoff Snapshot History

| Timestamp (ISO-8601) | Snapshot | Git HEAD | Summary |
| :--- | :--- | :---: | :--- |
| `2026-12-20T07:19:28+07:00` | [HANDOFF_20261220_071928.md](docs/handoffs/HANDOFF_20261220_071928.md) | `a514228` | Balance & economy pass (draft-hog fix, smoothed spin cost & quadratic wave curve, tightened tax, 2-pass `bw_chance`, tower buff, smart bot merges); avg wave `9.67 → 19.0`, Local AI audit `~80%` |
| `2026-12-20T06:34:10+07:00` | [HANDOFF_20261220_063410.md](docs/handoffs/HANDOFF_20261220_063410.md) | `a514228` | Added HUD `Replay` button + log rotation tests, Method A (`local_ai_player.gd`), Method B (`local_ai_vision_player.ps1`), and continuous loop flags (`-PlayerMode`, `-Until`, `-DurationMinutes`) |
| `2026-12-20T06:04:09+07:00` | [HANDOFF_20261220_060409.md](docs/handoffs/HANDOFF_20261220_060409.md) | `a514228` | Feature-based QA gate (`F01..F06` PASS) → 3-strategy Playgame telemetry + Economy/Balance audit + Local AI triage + Dev Feedback (`BUG`/`F9`) + Computer Use Pass 1→2 |

---

## Quick-Start Commands

```powershell
Set-Location "D:\Workspace\PERSONAL\antigravity\MyColorBook"
$env:LOCAL_AI_API_KEY = "<key-strata-cua-anh>"   # for live AI play & Stage 3 audit

# Bot playgame continuous until 07:00 + final Local AI balance audit
powershell -ExecutionPolicy Bypass -File .\tools\feature_test_and_playgame.ps1 -PlayerMode bot -Until "07:00" -MaxWaves 15 -WithLocalAI

# Method A — Local AI self-play via State JSON (headless, fast)
powershell -ExecutionPolicy Bypass -File .\tools\feature_test_and_playgame.ps1 -PlayerMode ai_state -Until "07:00" -MaxWaves 15 -WithLocalAI -AuditEveryRound

# Method B — Local AI self-play via Vision + Win32 mouse clicks (live GUI)
powershell -ExecutionPolicy Bypass -File .\tools\feature_test_and_playgame.ps1 -PlayerMode ai_vision -DurationMinutes 30 -VisionMaxSteps 25 -WithLocalAI
```

For full architecture, modified files, verification matrix, and open items, read the latest snapshot: **[docs/handoffs/HANDOFF_20261220_071928.md](docs/handoffs/HANDOFF_20261220_071928.md)**.
