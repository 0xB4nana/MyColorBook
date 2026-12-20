# Hướng dẫn sử dụng Test & Telemetry — *Ari & Nami: Storybook Color Defense*

Tài liệu này hướng dẫn cách chạy toàn bộ hệ thống kiểm thử của dự án (Godot `4.8-stable`): từ test đơn lẻ, giao diện, nút báo lỗi dev (`BUG` / `F9`), đến pipeline tự động 3 giai đoạn (Feature Gate → Playgame Telemetry → Local AI Audit) và cách đọc log cân bằng kinh tế.

---

## 1. Tổng quan quy trình Test 3 giai đoạn

```text
Stage 1: Feature Gate (F01..F06)     -->  Unit tests (14 suites) + Popup UI tests (+ tùy chọn Computer Use)
                 | (PASS)
Stage 2: Playgame Telemetry          -->  Chơi thực tế bằng bot / ai_state / ai_vision -> ghi playtest_*.jsonl
                 |
Stage 3: Local AI Audit              -->  Phân tích kinh tế, lạm phát mực B/W, breach spike & gợi ý cân bằng
```

- **Stage 1** là cổng chặn cứng: nếu Unit test hoặc UI test fail, pipeline dừng ngay và không sang Stage 2.
- **Stage 2** chạy game theo seed/chiến thuật, ghi toàn bộ sự kiện vào `godot/logs/playtest_YYYYMMDD_HHMMSS_mmm.jsonl` và xuất bảng tổng hợp + cờ cảnh báo tự động (`HIGH_SPIN_DRAIN`, `EARLY_WALL_BREACH`, ...).
- **Stage 3** gửi báo cáo/log lên Local AI (Strata LAN) để review cân bằng và đề xuất điều chỉnh.

---

## 2. Chuẩn bị môi trường

Luôn mở PowerShell tại thư mục gốc của repo trước khi chạy lệnh (tránh chạy nhầm từ `C:\WINDOWS\System32`):

```powershell
Set-Location "D:\Workspace\PERSONAL\antigravity\MyColorBook"
```

### Đường dẫn Godot `4.8-stable`
- `run_godot.ps1` mặc định trỏ tới `D:\Workspace\PERSONAL\antigravity\godot\Godot_v4.8-stable_win64.exe`.
- Nếu máy khác lưu Godot ở đường dẫn khác, set biến môi trường hoặc truyền `-GodotPath`:

```powershell
$env:GODOT_BIN = "C:\path\to\Godot_v4.8-stable_win64.exe"
# hoặc
powershell -ExecutionPolicy Bypass -File .\run_godot.ps1 -Play -GodotPath "C:\path\to\Godot_v4.8-stable_win64.exe"
```

### Tự động import (khắc phục lỗi mở game trắng trang)
Khi mới clone repo (chưa có `godot/.godot/global_script_class_cache.cfg`), `run_godot.ps1` tự động chạy `--headless --import`. Để ép reimport thủ công:

```powershell
powershell -ExecutionPolicy Bypass -File .\run_godot.ps1 -Reimport
```

### Biến môi trường Local AI (chỉ cần khi chạy `ai_state`, `ai_vision`, hoặc `-WithLocalAI` / `-AuditEveryRound`)
> **Lưu ý bảo mật:** Không bao giờ hardcode API key vào file code hoặc commit lên Git. Chỉ set trong phiên PowerShell hiện tại:

```powershell
$env:LOCAL_AI_API_KEY  = "<key-strata-cua-ban>"
$env:LOCAL_AI_BASE_URL = "http://192.168.1.79:8080"        # tùy chọn (mặc định)
$env:LOCAL_AI_MODEL    = "qwen4-35b-a3b-ud-q4_k_xl"        # tùy chọn (mặc định)
```

---

## 3. Chạy từng loại Test đơn lẻ (`run_godot.ps1`)

### 3.1. Chơi thủ công (`-Play`) + Dev Feedback (`BUG` / `F9`) + `Replay`
```powershell
powershell -ExecutionPolicy Bypass -File .\run_godot.ps1 -Play
# Hoặc truyền seed cố định để tái hiện bug:
powershell -ExecutionPolicy Bypass -File .\run_godot.ps1 -Play -UserArgs "--seed=504"
```
- **Nút `BUG` (`F9`):** Mở modal báo lỗi dev-only, tự động chụp screenshot trước khi mở modal, thu thập trạng thái game, console logs, recent actions, các bước tái hiện và **redact PII/secret** (email, API key, token, mật khẩu, IPv4, đường dẫn user). Bundle lưu tại `godot/bug_reports/` (đã gitignore) gồm `bug_report.md`, `bug_report.json`, `screenshot.png`.
- **Nút `Replay`:** Luôn hiển thị trên HUD và màn hình kết thúc (`GAME_OVER` / `VICTORY`). Bấm để đóng log cũ (`RESTARTED` nếu đang giữa ván) và mở ngay ván mới kèm file `playtest_*.jsonl` mới.

### 3.2. Unit Tests (`-HeadlessTests`) — 14 Suites (`F01..F06`)
```powershell
powershell -ExecutionPolicy Bypass -File .\run_godot.ps1 -HeadlessTests
```
Kết quả đạt chuẩn: `ALL_TESTS_PASSED (14 suites)`.

| Feature | Khu vực kiểm thử | Suites trong `godot/tests/run_tests.gd` |
| :--- | :--- | :--- |
| **F01** | Slot 4x5 & Ink Economy | Suites 1, 5, 11 |
| **F02** | Color Mixing, Recipes & Research | Suites 2, 3, 12 |
| **F03** | Builder/Researcher Draft, Bench & Merge | Suites 4, 6, 7 |
| **F04** | 16-Wall Citadel, Combat & Timed Builders | Suites 8, 9, 13 |
| **F05** | Tax Cycles, Debt Strikes, Shop & Victory | Suite 10 |
| **F06** | 3D Diorama UI, Overlays, Replay & Dev Feedback | Suite 14 *(kết hợp `popup_ui_test.gd`)* |

### 3.3. UI, Overlay & Replay Tests (`-UiTests`)
```powershell
powershell -ExecutionPolicy Bypass -File .\run_godot.ps1 -UiTests
```
Kiểm tra các popup/modal, phím `Escape`, trạng thái nút `SHOP`, overlay `GAME_OVER`/`VICTORY`, luồng `Replay` xoay file log. Kết quả đạt chuẩn: `Popup UI failures: 0`.

### 3.4. Computer Use GUI Playtest (`tools/computer_use_playtest.ps1`)
Mở cửa sổ game thật, thao tác chuột/bàn phím Win32, test gửi bug report có PII để kiểm tra redaction và lưu ảnh chụp vào `godot/bug_reports/_cu_shots`:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\computer_use_playtest.ps1 -Seed 504
```

### 3.5. Chạy trực tiếp runner Playgame / Local AI State Player
```powershell
# Bot playgame headless trực tiếp
powershell -ExecutionPolicy Bypass -File .\run_godot.ps1 -Playgame -UserArgs "--seeds=504,707,909","--max-waves=15","--strategies=balanced,spin_heavy,builder_focus"

# Local AI State Player headless trực tiếp (Phương án A)
powershell -ExecutionPolicy Bypass -File .\run_godot.ps1 -LocalAiPlay -UserArgs "--seed=504","--max-waves=15","--max-decisions=220"
```

---

## 4. Pipeline đầy đủ `tools/feature_test_and_playgame.ps1`

### 4.1. Bảng tham số chính

| Tham số | Mặc định | Ý nghĩa |
| :--- | :--- | :--- |
| `-PlayerMode` | `bot` | Chế độ chơi Stage 2: `bot`, `ai_state`, hoặc `ai_vision` |
| `-Seeds` | `"504,707,909"` | Danh sách seed gốc phân tách bằng dấu phẩy |
| `-MaxWaves` | `15` | Giới hạn số wave mỗi ván test |
| `-Strategies` | `"balanced,spin_heavy,builder_focus"` | Danh sách chiến thuật (áp dụng cho `bot`) |
| `-Until` | `""` | Chạy lặp liên tục tới mốc giờ (VD: `"07:00"`, `"23:30"`) |
| `-DurationMinutes` | `0` | Chạy lặp liên tục trong số phút chỉ định (VD: `30`) |
| `-MaxRounds` | `0` | Giới hạn số vòng lặp (`0` = 1 vòng nếu không đặt giờ, hoặc lặp tới giờ) |
| `-IntervalSeconds` | `5` | Thời gian nghỉ giữa các vòng lặp |
| `-AiMaxDecisions` | `220` | Giới hạn số quyết định mỗi ván cho `ai_state` |
| `-VisionMaxSteps` | `20` | Giới hạn số bước thao tác chuột mỗi ván cho `ai_vision` |
| `-IncludeComputerUse` | tắt | Bật kiểm thử `computer_use_playtest.ps1` ở Stage 1 |
| `-WithLocalAI` | tắt | Chạy Stage 3 Local AI Audit ở cuối phiên |
| `-AuditEveryRound` | tắt | Chạy Stage 3 Local AI Audit sau **mỗi vòng lặp** |
| `-FallbackOnAiError` | tắt | Cho phép fallback về logic thông minh khi Local AI lỗi |
| `-ReportOutPath` | `""` | Đường dẫn file Markdown lưu báo cáo (tùy chọn) |

### 4.2. So sánh 3 chế độ `-PlayerMode`

| Chế độ | Cách hoạt động | Tốc độ | Cần API Key? | Phù hợp khi |
| :--- | :--- | :---: | :---: | :--- |
| **`bot`** | Headless, deterministic, 3 chiến thuật (`balanced`, `spin_heavy`, `builder_focus`) | Rất nhanh (~15–25s/3 seeds) | Không | Benchmark hồi quy, so sánh Before/After khi cân bằng |
| **`ai_state`** *(Phương án A)* | Headless, Godot `HTTPRequest` gửi State JSON sang Local AI | Trung bình | Có | Kiểm tra Local AI ra quyết định chiến thuật theo luật & kinh tế |
| **`ai_vision`** *(Phương án B)* | Mở GUI thật, chụp ảnh màn hình + gửi Local AI multimodal + click chuột Win32 | Chậm | Có | Kiểm tra UI/layout/tầm nhìn thực tế như người chơi |

### 4.3. Các lệnh mẫu hay dùng

```powershell
# 1. Benchmark nhanh 15 wave bằng bot (không cần API key)
powershell -ExecutionPolicy Bypass -File .\tools\feature_test_and_playgame.ps1 -PlayerMode bot -Seeds "504,707,909" -MaxWaves 15

# 2. Probe sâu 25 wave để kiểm tra đường cong Cycles 3-5
powershell -ExecutionPolicy Bypass -File .\tools\feature_test_and_playgame.ps1 -PlayerMode bot -Seeds "504,707,909" -MaxWaves 25

# 3. Chạy bot liên tục tới 07:00 sáng + Local AI Audit ở cuối phiên
powershell -ExecutionPolicy Bypass -File .\tools\feature_test_and_playgame.ps1 -PlayerMode bot -Until "07:00" -MaxWaves 15 -WithLocalAI

# 4. Phương án A: Local AI tự chơi qua State JSON, audit mỗi vòng
powershell -ExecutionPolicy Bypass -File .\tools\feature_test_and_playgame.ps1 -PlayerMode ai_state -Until "07:00" -MaxWaves 15 -AiMaxDecisions 220 -WithLocalAI -AuditEveryRound

# 5. Phương án B: Local AI nhìn màn hình & click chuột trong 30 phút
powershell -ExecutionPolicy Bypass -File .\tools\feature_test_and_playgame.ps1 -PlayerMode ai_vision -DurationMinutes 30 -VisionMaxSteps 25 -WithLocalAI
```

---

## 5. Đọc log Telemetry & Audit bằng Local AI

### 5.1. Vòng đời file log
Mỗi ván game (chơi tay hoặc chạy test) sinh một file JSONL tại `godot/logs/playtest_YYYYMMDD_HHMMSS_mmm.jsonl`:
- Bắt đầu ghi khi vào ván (`run_start`).
- Ghi các sự kiện: `spin`, `draft_symbol`, `color_mix`, `build_action`, `bench_recycle`, `wave_start`, `wave_end`, `tax`, ...
- Kết thúc ghi kèm lý do: `GAME_OVER_HP`, `GAME_OVER_DEBT`, `VICTORY`, `RESTARTED` (khi bấm `Replay` giữa ván), hoặc `PLAYGAME_CAP` / `DECISION_CAP`.
- *(Các file log mới đã được ignore trong `.gitignore` để không làm bẩn repo.)*

### 5.2. Phân tích log & gọi `local_ai_game_tester.ps1`
```powershell
# Phân tích thống kê nhanh bằng Python
python .\tools\analyze_playtest_log.py .\godot\logs\playtest_<timestamp>.jsonl

# Audit 1 file log playtest bằng Local AI
powershell -ExecutionPolicy Bypass -File .\tools\local_ai_game_tester.ps1 -AuditPlaytestLog -PlaytestLogPath ".\godot\logs\playtest_<timestamp>.jsonl"

# Audit 1 bundle bug report từ nút BUG (F9)
powershell -ExecutionPolicy Bypass -File .\tools\local_ai_game_tester.ps1 -InspectBundle ".\godot\bug_reports\<folder>"

# Phân tích 1 screenshot bất kỳ
powershell -ExecutionPolicy Bypass -File .\tools\local_ai_game_tester.ps1 -Screenshot ".\godot\bug_reports\<folder>\screenshot.png"
```

### 5.3. Ý nghĩa chỉ số & cờ cảnh báo
- **`Net/Spin (B/W)`**: Mức lãi/lỗ mực Đen/Trắng trung bình mỗi lượt quay sau khi trừ chi phí spin.
- **`Combat +(B/W)`**: Tổng mực Đen/Trắng rơi từ hạ quái trong cả ván.
- **`Mix (Ok/All)`**: Tỷ lệ pha màu thành công / tổng lần thử.
- **`Spawn/Kill/Leak`**: Tổng quái sinh / hạ / lọt qua thành.
- **`Breaches`**: Số lần tường thành bị vỡ (mỗi lần vỡ có thể phá hủy tháp đặt trên ô tường đó).
- **`HIGH_SPIN_DRAIN`**: Cảnh báo chi phí quay đang rút cạn B hoặc W quá nhanh.
- **`EARLY_WALL_BREACH`**: Cảnh báo vỡ tường ngay trong W1–W5 (dấu hiệu mất cân bằng đầu game hoặc thiếu phòng thủ).

---

## 6. Xử lý lỗi thường gặp (Troubleshooting)

| Lỗi gặp phải | Nguyên nhân | Cách khắc phục |
| :--- | :--- | :--- |
| `The argument '.\tools\feature_test_and_playgame.ps1' ... does not exist` | PowerShell đang đứng ở thư mục khác (VD: `C:\WINDOWS\System32`) | Chạy `Set-Location "D:\Workspace\PERSONAL\antigravity\MyColorBook"` trước khi chạy lệnh |
| Mở game lên trắng trang | Thiếu cache import `godot/.godot/global_script_class_cache.cfg` | Chạy `powershell -ExecutionPolicy Bypass -File .\run_godot.ps1 -Reimport` |
| `HTTP 401 Unauthorized` / `missing or wrong API key` | Chưa set `$env:LOCAL_AI_API_KEY` trong shell hiện tại | Set `$env:LOCAL_AI_API_KEY = "<key>"` (không ảnh hưởng chế độ `-PlayerMode bot` không có `-WithLocalAI`) |
| `ai_state` dừng sớm với `DECISION_CAP` | Số quyết định trong 1 ván chạm giới hạn | Tăng `-AiMaxDecisions 250` hoặc `300` |
| `Access is denied` khi gọi Godot trong sandbox | Một số môi trường agent chặn truy cập binary ngoài workspace | Chạy trực tiếp trong terminal của bạn hoặc cấp quyền cho binary Godot |
