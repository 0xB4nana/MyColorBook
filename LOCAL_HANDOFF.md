# LOCAL HANDOFF — Spin of the City Lord (Into a Landlord)

> **Mục đích tài liệu:** Bàn giao trọn vẹn bối cảnh thiết kế, tài liệu kỹ thuật, mockup UX/UI tương tác, quy chuẩn Asset & Prompt gen ảnh để phát triển trực tiếp trên **Godot `4.7.2` (GDScript, Phương án A — Direct Files + CLI Headless)** trên máy Local.

---

## 1. Trạng Thái Dự Án Hiện Tại

- **Concept Chính Đang Triển Khai (Concept B — *Spin of the City Lord* · `v2.19` — CITADEL-WIDE ROAMING AUTO-HEROES + 3-BEZEL GAMBLE HEADER + POST-SPIN L→R STAGGERED DRAFTS + OPEN >8 RELICS + UNIFIED TAX→SYMBOL→RELIC):** Game Pixel Art kết hợp **Thủ Thành Diorama 2.5D `12×12` (Auto-Hero chạy khắp thành chủ `4/4` ô bảo vệ `360°`, bỏ đứng trên tường · Lính/Cung thủ bảo vệ vòng quanh vị trí đặt nhà · Huy hiệu Wave Ngày/Đêm PNG)** × **Máy Gamble `4×5` Hoàng Gia (Header 3 ô Remove/Gold/Reroll · Đợi quay xong mới thả 3 thẻ lần lượt trái→phải · Gộp Thuế→Symbol→Relic · Khoang Relic tự do >8 ô)** × **Auto-Merge `★1→★3`** × **3 Quốc Gia**.
- **2 Tài liệu Thiết kế đã duyệt (Sẵn sàng Code Chặng 1):**
  - Deckbuilder (`v3.5`): [Concept_B_Slot_Symbols_And_Items_Design.md](file:///d:/workspace/PERSONAL/antigraivity/landlord/docs/Concept_B_Slot_Symbols_And_Items_Design.md) *(46 Symbols · 35 Items · 6 Essences)*.
  - Chiến đấu (`v1.5`): [Concept_B_Combat_Walls_Heroes_And_Counters_Design.md](file:///d:/workspace/PERSONAL/antigraivity/landlord/docs/Concept_B_Combat_Walls_Heroes_And_Counters_Design.md) *(Tường, 6 Công sự gồm `Sky Net Trap`, Quân & Cứu Thương `Max 5` + XP `★1→★3`, 6 Auto-Heroes cơ động toàn thành `4.4` ô, Khắc hệ & 10 Quái Flood + 3 Boss)*.
- **Concept Lưu Trữ Tham Khảo (Concept A — *Into a Landlord 8×8*):** Ý tưởng bàn cờ 8×8 theo lượt kiểu *Into the Breach* + Độ phù hợp môi trường + Vòng lặp Dân cư/Hero (đã lưu gọn trong `docs/` để tham chiếu khi cần).

---

## 2. Toàn Bộ Quyết Định Đã Chốt Cho Concept B (Agent Local Không Cần Hỏi Lại)

### 2.1. Vòng Lặp Cốt Lõi (3 Map × 20–30 Màn Horde Siege) & Luật Thuế / Nợ 3 Kỳ
- **Chiến dịch 3 Map (1 Wave = 1 Màn, có Cooldown màn):** Mỗi Map gồm **20–30 màn** (chuẩn `25 màn/Map`); mỗi `5 màn` đóng Thuế 1 lần; cuối mỗi Map có Map Boss. **Khi qua Map mới, toàn bộ Symbols & Items được GIỮ NGUYÊN 100%.**
- **Quái Flood & Tường/Trụ Tiêu Hao (`Breach Repair Lock`):** Quái tràn đa hướng công phá Trụ & Tường Thành. Sửa chữa tốn `3G + 3 Gỗ/Đá` hồi dần `30% Max HP` trong `5s` (vẫn chịu sát thương khi đang sửa). Nếu **Tường vỡ (`0 HP · BREACH`)**, **KHÓA sửa chữa khi còn quái đứng trong lỗ hổng**; phải đẩy lùi/dọn sạch quái mới dựng lại Tường được!
- **Hero 100% Tự Động Cơ Động Toàn Thành (`v2.19` — `PATROL` vs `ENGAGE`, Không Còn Đứng Trên Tường):** Không điều khiển tay. Toàn bộ Hero (`tối đa 4 slot`) tập kết tại sân Thành Chủ (`home_pos`), **tự động cơ động khắp phạm vi toàn thành (`4.4` ô quanh Thành Chủ)** để ứng cứu mọi mặt trận: tướng `Melee` chủ động lao ra chặn & càn quét quái đang công phá Tường/vào thành; tướng `Ranged` ưu tiên quái bay và di chuyển vào tầm bắn hiệu quả nhất. Chi tiết xem tại `docs/Concept_B_Combat_Walls_Heroes_And_Counters_Design.md` (`v1.5`).
- **Mở Máy Gamble `4×5` Trực Tiếp Giữa Trận & Slow-Mo `0.25×` Thông Minh (`v2.8`):** Khi đang mở Tab `🎰 4×5` giữa Wave và **còn lượt quay/Draft**, chiến trường tự **Slow-mo `0.25×`**. Khi **quay hết lượt trong kỳ hoặc chạm màn Tax**, chế độ `0.25×` tự động tắt về `1×`; đồng thời người chơi có thể bấm trực tiếp nút `SLOW-MO 0.25x [ON/OFF]` trên góc bản đồ để bật/tắt thủ công.
- **Nâng Cấp Mới Nhất (`v2.16 – v2.19`):** Đại tu **UX/UI liền lạc (`tools/gen_ui_seamless_v216.py`)** + **Hoạt ảnh Gamble Cartoon & Luồng Thuế Hợp Nhất (`v2.17 – v2.18`)** + **Hero Cơ Động Toàn Thành (`v2.19`)**: tủ Gamble `4×5` có header 3 ô trên nóc (`[ico_remove]` trái · `[-Gold]` giữa · `[ico_reroll]` phải), bắt buộc đợi quay xong + ăn mừng mới thả 3 thẻ Draft **xuất hiện lần lượt từ trái sang phải**, **bỏ khung giới hạn 8 Relic** để vùng trống dưới tủ chứa không giới hạn Relic (`HFlowContainer` + `ScrollContainer`), **bỏ Tab Tax riêng** để chạy nối tiếp **`TAX` → `TAX_SYMBOL_DRAFT` (3 Symbol) → `TAX_DRAFT` (3 Relic) → `SHOP`** ngay trên khung Gamble, **Nhà Quân bảo vệ quanh ô công trình (`1.15–1.20` ô)**, và **Auto-Hero rời đỉnh tường sang tự do tuần tra & thủ thành toàn bộ phạm vi thành (`4.4` ô)**.
- **2 Màn Chuyển & Thuế Hợp Nhất (`mỗi 5 màn`):** Đóng Tax (`TAX`, hoặc Ghi Nợ/Bán tháo) → Chọn `1/3 Symbol` (`TAX_SYMBOL_DRAFT`) → Chọn `1/3 Relic` (`TAX_DRAFT`) → Shop Thành Phố (`SHOP`).

### 2.2. Máy Quay `4×5` Unlimited Deck, Starter Deck 7 Ô & 3 Quốc Gia
- **Luật Deck `> 20` ô thì Random:** Mọi Spawner không bị chặn ở ngưỡng 20 ô; khi `Deck > 20`, mỗi Spin bốc ngẫu nhiên 20 lá lên `4×5` (trừ tối đa 2 ô Khóa `Xúc Xắc Bạc`).
- **Starter Deck 7 Ô Mới (`100% Common`):** `2× Khu Rừng`, `1× Mầm Cây`, `1× Quặng Đá`, `1× Đồng Xu Vàng`, `1× Tiều Phu`, `1× Thợ Đào Mỏ` (`Thợ Rèn` đã lên `VR` trong bản thiết kế `v3.0` gồm **46 Symbols · 35 Items · 6 Essences**).
- **3 Quốc Gia Chọn Đầu Run (Data-Driven dùng chung schema `Mat-A/B/C` + `Gold`):**
  - **Quốc gia 1 (MVP Full):** *Vương Quốc Aethel* (Fantasy — Gỗ/Đá/Mana; Nội tại: Merge lên `★2`/`★3` hoàn thưởng `+8G`/`+20G`).
  - **Quốc gia 2 (Blueprint):** *Liên Minh Bánh Răng* (Steampunk — Than/Thép/Điện; Nội tại: Spin giữa Wave tăng `+20%` tốc đánh 4s).
  - **Quốc gia 3 (Blueprint):** *Đô Thị Tân Kỷ Nguyên* (Sci-Fi — Quặng/Vi mạch/Lõi; Nội tại: `1` Reroll miễn phí ở mọi Draft & Shop).

### 2.3. Kinh Tế Thống Nhất, 5 Phẩm Cấp & Luật Combat / Nâng Cấp
- **3 Tầng Tài Nguyên & 5 Phẩm Cấp (`Common → Legend`):** **Vàng** đến từ Vòng quay `4×5` + Giết quái; **Gỗ/Đá/Mana** đến từ Vòng quay; **5 Vật Liệu Đặc Biệt** rơi từ **Vòng quay (`Lò Tinh Luyện / Rương Hoàng Gia`)**, xuất hiện ngẫu nhiên ở **Shop Thành Phố**, rớt `+1` ngẫu nhiên ở **Màn Thuế Mini-Boss (`5, 10, 15, 20, 25`)**, và rơi chắc chắn khi **Giết Map Boss**.
- **Hero Ngất & Hồi Sinh:** Khi Hero hết HP giữa Wave sẽ ngất tại chỗ và tự **hồi sinh 100% HP sau `12 giây`** (`9 giây` ở `★3`); hết Wave tự hồi đầy máu.
- **Trụ Cơ Bản vs. Trụ Nâng Cao:**
  - **4 Trụ Cơ Bản** (*Cung, Pháo Đá, Tháp Phép, Doanh Trại*): Xây (`★1`) & nâng cấp (`★2 → ★3`) bằng **Vàng + Gỗ/Đá/Mana** (lên `★3` tốn thêm `1` Vật Liệu Đặc Biệt).
  - **5 Trụ Nâng Cao** (*Hỏa Long, Băng Phong, Lôi Đài, Tháp Thu Thuế, Đài Vệ Binh*) & **4 Hero**: Lấy từ Máy quay `4×5` hoặc Shop; nâng sao bằng **kéo Merge 2 bản sao giống nhau cùng cấp** HOẶC chế tạo/đột phá trực tiếp bằng **Vàng + Vật liệu + Vật Liệu Đặc Biệt**.
- **5 Ngọc Thuộc Tính & 6 Phản Ứng Nguyên Tố:** `FIRE`, `ICE`, `LIGHTNING`, `POISON`, `LIGHT`. Khi Trụ/Hero `★2+` gắn 2 Ngọc khác loại sẽ kích hoạt phản ứng (*Melt `×1.5`*, *Superconduct trừ 40% Armor AoE*, *Combustion nổ độc*, *Corrosive Arc*, *Solar Flare*, *Prism Freeze*; cooldown `1.5s`/mục tiêu).

### 2.4. Bố Cục UX/UI v6 Đã Chốt (Tỉ lệ 35% / 65% — Xem `mockups/city_lord_ui_v6.html`)
- **Top HUD siêu gọn:** Huy hiệu Quốc gia & Map (`AETHEL · MAP 1 M12/25`), Vàng, 3 Tài nguyên (`16×16` PNG), **2+ Khoáng Tinh Đặc Biệt (`SpecMat`)**, City HP, Spin, Tax, Nợ (`0/3`).
- **Bên Trái (`35%`, thu gọn còn nút `>>` qua `<<` ở tiêu đề):** Khối **`Gamble 4×5`** (làm mới `spins_used` sau mỗi Wave, viền 5 phẩm cấp `C→L`, Cần gạt `-1G`, Click-to-Inspect `Pass 0→4`, khay **8 Items**), kèm **thanh Tab ngang 4 nút thuần Icon (`Gamble / Tax / Shop / Deck`) nằm ngay phía dưới**. Shop luôn cho phép tuyển thêm **Royal Builder** (`khởi đầu 2 người`, tối đa `6`).
- **Bên Phải (`65%`, bung lên `~95%` khi bấm `<<`):** **Chiến Trường Diorama `12×12` ô địa hình** luôn hiển thị (`4×4` khu Thành Chủ ở tâm, `8` ô L3 nội thành & `8` ô L1 ngoại vi, địa hình tương tác Sông/Cầu/Núi/Rừng/Đất nứt/Vực thẳm + Tooltip soi ô góc dưới phải) + Khay Đáy **6 Tab thuần Icon** (`Bench Merge`, `Build Towers`, `Fortifications`, `4 Walls & Repair`, `Gems & Counters`, `Auto-Heroes`, `▶ START WAVE`).

### 2.5. Pipeline Sản Xuất Asset & Hoạt Hình Đã Chốt (Pure 2D Crisp + *Agent Sprite Forge*)
- **Style 1 Pure 2D Pixel Art:** Xử lý bằng `tools/normalize_assets.py` (`downsample_pixel_crisp` + viền `#231410` `1px`) + Hi-Bit Battlefield Plate `420×220` qua *Agent Sprite Forge* (`hibit_plate.py`).
- **Sprite-Sheet Hoạt Hình 2D (`PNG 128×32` + `.gif` + `.json`):** Gen 4 frame `2×2` (`Idle, Walk, Attack, Skill-Hit`) bằng *Agent Sprite Forge* (`route_media.py --route codex-cli`) và đóng gói qua `tools/slice_anim_sheet.py` — nền trong suốt, căn đáy chung dùng trực tiếp cho **Web Canvas & Godot 4 (`SpriteFrames`)**, kết hợp Procedural VFX 60 FPS.
- **Tài nguyên Quốc gia 1 đã sẵn sàng:** Bộ nền tảng `51` sprite + đợt bổ sung MVP Chặng 1 Horde Siege (`1` Map 1 Horde `420×220` + `24` sprite Tường/Công sự/SpecMat/2 Hero mới/8 Symbols mới + `4` Sprite-Sheet hoạt hình `Vanguard, Lyra, Goblin, Bat Rider`) tại `approved_assets/aethel/` & `web/public/assets/`.

---

## 3. Cấu Trúc Thư Mục Trong Gói Bàn Giao

- `LOCAL_HANDOFF.md` — Tài liệu bàn giao tổng hợp này.
- `docs/Concept_B_CityLord_GDD.md` — Master GDD `v2.3` chính thức của Concept B.
- `docs/Concept_B_Slot_Symbols_And_Items_Design.md` — Tài liệu thiết kế Deckbuilder `v3.1` (`46 Symbols · 35 Items · 6 Essences`).
- `docs/Concept_B_Combat_Walls_Heroes_And_Counters_Design.md` — Tài liệu thiết kế Chiến đấu `v1.1` (Phòng tuyến 3 Lớp, Tường, 5 Công sự, 6 Auto-Heroes 2 trạng thái, Breach Repair Lock, Khắc hệ & 10 Quái Flood + 3 Boss).
- `docs/Concept_B_Balance_And_Assets_Spec.md` — Quy chuẩn Asset Pixel Art, Asset Manifest Godot 4, công thức sát thương, 6 Phản ứng Nguyên tố & bảng chỉ số Trụ/Hero/Quái Kỳ 1→6.
- `docs/Concept_B_Asset_Production_Kit.md` — Bộ 4 Style Prompt & Checklist Asset (gồm Đợt 1–2 `51` PNG + Đợt 2.5 Horde Siege `25` sprite mới & `4` Sprite-Sheet `128×32`).
- `mockups/city_lord_ui_v6.html` — Bản prototype UX/UI `v6` Horde Flood Siege × `4×5` Unlimited (cùng các bản tham khảo cũ `v2–v5`).
- `godot/` — Project chính thức trên **Godot `4.7.2` (GDScript)** triển khai Chặng 1 (`UX/UI v6`, `SlotEngine`, `BattleEngine`, `RunState`, Asset `Nearest`, Unit Tests headless tại `godot/tests/run_tests.gd`).
- `tools/sync_godot_assets.ps1` & `run_godot.ps1` — Script đồng bộ asset từ `approved_assets/aethel/` sang `godot/assets/` và mở nhanh Editor / chạy game trên Godot `4.7.2`.
- `web/` — Prototype Web App MVP `v1` trước đây (giữ lại làm tham khảo).
- `docs/Into_a_Landlord_GDD.md`, `docs/data_schema_spec.md`, `docs/concept_A_notes.md` — Bộ tài liệu lưu trữ Concept A & Data Schema tham khảo.
- `mockups/city_lord_ui_v5.html` — Bản prototype UX/UI v5 chuẩn 35%/65% mở chạy trực tiếp trên trình duyệt (kèm `v2`, `v3`, `v4`, ảnh `city_lord_gameplay_ui_v1.jpg`, `reference_ui.png`, và mockup Concept A `sample_stage_8x8.html`, `layer_architecture_explorer.html`).
- `raw_assets/` & `approved_assets/` — Thư mục chờ chứa ảnh raw từ `codex-imagen` và thành phẩm đã cắt chuẩn `32×32` / slice strip.

---

## 4. Lệnh Cài Đặt & Chạy Godot 4.7.2 Trên Máy Local

- **Godot 4.7.2 đã cài tại:** `E:\Godot_v4.7.2-stable_win64.exe\`
  - Editor GUI: `E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`
  - Headless CLI: `E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`
- **Đồng bộ Asset & Mở Game nhanh:**
  1. Đồng bộ asset Style 1 vào Godot: `powershell -ExecutionPolicy Bypass -File tools\sync_godot_assets.ps1`
  2. Chạy thẳng game (`-Play`) hoặc mở Godot Editor: `powershell -ExecutionPolicy Bypass -File run_godot.ps1 -Play`
  3. Chạy Unit Tests headless: `& "E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "godot" -s res://tests/run_tests.gd`
  4. Playtest Telemetry & Balance Analyzer: khi chơi thật (`run_godot.ps1 -Play`), game tự ghi log sự kiện JSONL vào `godot/logs/playtest_YYYYMMDD_HHMMSS_mmm.jsonl` (mỗi sự kiện có timestamp `at` / `unix_ms`, tự thêm hậu tố chống ghi đè nếu mở nhiều ván liên tiếp) và cập nhật `godot/logs/latest_path.txt` (tắt bằng `--no-log`; tự động bỏ qua khi chạy `--demo-*` / `--screenshot=`). Phân tích báo cáo cân bằng bằng lệnh: `python tools/analyze_playtest_log.py` (hoặc `--list` để liệt kê toàn bộ các ván đã chơi, hoặc truyền đường dẫn file `.jsonl` cụ thể).

---

## 5. Prompt Bàn Giao Cho Agent Trên Máy Local (Copy & Dán)

Anh mở thư mục dự án trên **Antigravity Desktop / IDE Local** và dán nguyên đoạn dưới đây để Agent local đọc hiểu 100% ngữ cảnh và bắt tay làm việc ngay:

> Hãy đọc các file trong dự án này theo đúng thứ tự: `LOCAL_HANDOFF.md`, `docs/Concept_B_CityLord_GDD.md`, `docs/Concept_B_Balance_And_Assets_Spec.md`, và `docs/Concept_B_Asset_Production_Kit.md` (cũng có thể mở `mockups/city_lord_ui_v5.html` để nắm chuẩn UX/UI 35%/65%).
> Hiện tại anh muốn triển khai theo trình tự:
> 1. Kiểm tra `codex-imagen` (`--smoke`) và công cụ `danielwh2/sprite-stacking` trên máy local, đồng thời viết 1 script Python chuẩn hóa asset (tách nền `#FF00FF`, cắt lưới `2×2` thành từng sprite `32×32` sạch viền `1px`, ép bảng màu Aethel, và gọi `views_to_slices.py` tạo preview xoay 360°).
> 2. Dùng `codex-imagen` gen thử 4 Style ở Mục 2 trong `docs/Concept_B_Asset_Production_Kit.md` (mỗi Style gồm Trụ 4-view + 4 Icon 5×5) vào `raw_assets/`, xử lý qua `sprite-stacking` và mở trang preview để anh chọn Style chốt hạ.
> 3. Sau khi chốt Style và gen xong Đợt 1 trong Checklist, dựng bản Web App MVP (Vite + React + TypeScript + Pixel Canvas) chơi hoàn chỉnh Quốc gia 1 (Vương Quốc Aethel) theo đúng UX/UI v5 (35% trái / 65% phải) để chuẩn bị port sang Godot 4.
