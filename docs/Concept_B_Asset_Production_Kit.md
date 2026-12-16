# SPIN OF THE CITY LORD — Bộ Kit Sản Xuất Asset (`Style 1 Pure 2D` + *Agent Sprite Forge*)

> **Trạng thái đã chốt sau thử nghiệm thực tế (v1.1):**  
> - **Đã khóa Style 1 (*Crisp 16-bit Medieval Kingdom*)** — màu tươi sáng, rõ nét, viền `#231410` `1px`.  
> - **Quyết định kỹ thuật Hybrid mới:** Đã **bỏ 4-view AI sprite-stacking 360° cho Trụ** (do góc xoay làm nhòe chi tiết) và chuyển sang **Pure 2D Pixel Art** (`48×48` Trụ/Xe Phá Thành, `64×64` Cổng Thành/Boss, `32×32` Symbols/Heroes/Quái/Ngọc) qua `tools/normalize_assets.py` (`downsample_pixel_crisp`), kết hợp **Agent Sprite Forge (`hibit_plate.py` `420×220`)** cho bản đồ nền chiến trường.  
> - **Quốc Gia 1 (*Vương Quốc Aethel*): Đã hoàn thành 51/51 PNG** (`approved_assets/aethel/` & `web/public/assets/`). Còn `items/*.png` hiện dùng ký hiệu icon tạm, có thể nâng cấp thành `32×32` Pixel Art sau khi chốt danh sách Items mở rộng tại [Concept_B_Slot_Symbols_And_Items_Design.md](file:///d:/workspace/PERSONAL/antigraivity/landlord/docs/Concept_B_Slot_Symbols_And_Items_Design.md).

---

## 1. Cách Chạy `codex-imagen` Đúng Chuẩn Trên Máy Anh

- **Chạy 1 prompt tạo ảnh thử Style:**  
  `node scripts/codex-imagen.mjs --timeout 300 --output raw_assets/style1_tower.png 'PROMPT_BEN_DUOI'`
- **Mẹo khóa đồng nhất Style sau khi anh đã chọn 1 tấm ưng ý nhất (`style_ref.png`):**  
  Dùng cờ **`-i`** của `codex-imagen` để đính kèm ảnh mẫu làm tham chiếu cho tất cả các ảnh sau — giúp 100% Trụ, Hero, Quái, Icon giữ đúng 1 nét vẽ và bảng màu:  
  `node scripts/codex-imagen.mjs -i raw_assets/style_ref.png --timeout 300 --output raw_assets/ten_file.png 'PROMPT_ASSET'`
- **Lưu ý cho Windows (CMD/PowerShell):** Nếu prompt dài, lưu nội dung prompt vào file `.txt` rồi chạy `--prompt-file ten_prompt.txt` để không bị lỗi dấu ngoặc kép.

---

## 2. Bộ 4 Style Thử Nghiệm Để Anh Chọn (Test Cùng 1 Trụ 4-Góc-Nhìn + 1 Cụm 4 Icon 5×5)

> **Tại sao test 2 tấm cho mỗi Style?**  
> Tấm **(A)** là **Trụ Hỏa Long `★2` dạng 4 góc nhìn ngang (`TOP, SIDE, FRONT, BACK`)** để mình cắt thử bằng `sprite-stacking` xoay 360° thật cho anh xem!  
> Tấm **(B)** là **lưới 2×2 gồm 4 Icon Máy Quay 5×5** (*Khu Rừng, Mỏ Đá, Xu Vàng, Thợ Rèn*) để kiểm tra độ dễ đọc ở kích thước nhỏ `32×32`!

---

### STYLE 1 — Crisp 16-bit Medieval Kingdom *(Tươi sáng, rõ nét kiểu Kingdom Rush × Stardew Valley)*
- **Cảm giác:** Rực rỡ, ấm áp, dễ tiếp cận số đông, phân biệt cực rõ giữa màu nền rừng xanh và hiệu ứng lửa/băng/vàng.
- **Prompt 1A (Trụ Hỏa Long 4-view cho `sprite-stacking`):**  
  `generate image follow this prompt, no refine: "Crisp 16-bit pixel art orthographic turnaround sheet of a medieval fantasy Fire Dragon Tower, strictly arranged in ONE single horizontal row of 4 evenly spaced views from left to right: TOP view (looking straight down), SIDE view (facing right), FRONT view, BACK view. Warm stone round tower with gold trim and glowing orange crystal flame brazier on top. Chunky solid silhouettes, NO 1px thin spikes, vibrant Kingdom Rush pixel art palette, warm dark brown outlines, flat solid pure magenta background #FF00FF, zero cast shadows, zero text, zero grid lines, crisp nearest-neighbor pixel edges."`
- **Prompt 1B (4 Icon 5×5 dạng lưới 2×2):**  
  `generate image follow this prompt, no refine: "2x2 grid of 4 crisp 16-bit pixel art game icons with generous solid magenta #FF00FF spacing between them, medieval fantasy bright Stardew Valley and Kingdom Rush palette, bold dark outlines, clean readable silhouettes at 32x32 resolution: top-left lush pine forest trees, top-right gray stone quarry rocks, bottom-left shiny golden coin with crown emblem, bottom-right sturdy blacksmith iron anvil and hammer. Flat solid #FF00FF background, zero text, zero borders, zero drop shadows."`

---

### STYLE 2 — Dark Gothic Parchment *(Tông trầm sắc sảo, đậm chất ảnh tham khảo Spin Hero × Loop Hero)*
- **Cảm giác:** Cá tính, sang trọng, độ tương phản cao (vàng kim, đỏ rượu vang, lam ma thuật nổi bật trên đá tối & gỗ trầm) — rất hợp vibe *"Vị Thành Chủ chịu áp lực Thuế & Nợ"*!
- **Prompt 2A (Trụ Hỏa Long 4-view cho `sprite-stacking`):**  
  `generate image follow this prompt, no refine: "Crisp 16-bit dark medieval pixel art orthographic turnaround sheet of a gothic Fire Dragon Tower, strictly arranged in ONE single horizontal row of 4 evenly spaced views from left to right: TOP view (straight down), SIDE view (facing right), FRONT view, BACK view. Dark slate stone cylindrical tower with antique brass bands and glowing crimson-orange ember brazier at the crown. Chunky readable voxel-friendly proportions, NO 1px floating pixels, high-contrast Spin Hero and Loop Hero pixel aesthetic, sharp black outlines, flat solid pure magenta background #FF00FF, zero shadows, zero text."`
- **Prompt 2B (4 Icon 5×5 dạng lưới 2×2):**  
  `generate image follow this prompt, no refine: "2x2 grid of 4 crisp 16-bit dark medieval pixel art slot icons separated cleanly on flat solid magenta #FF00FF background, high-contrast Spin Hero and Loop Hero palette, crisp 1px black outlines, bold iconic readability: top-left dark emerald pine tree cluster, top-right chiseled dark stone blocks, bottom-left antique hammered gold coin, bottom-right gothic iron anvil with glowing red embers. No text, no frame boxes, no shadows."`

---

### STYLE 3 — Chunky Voxel Diorama *(Bầu bĩnh, tối ưu 100% cho `sprite-stacking` xoay 360°)*
- **Cảm giác:** Hiện đại, mượt mắt, các khối bo tròn dày dặn — khi chạy qua `danielwh2/sprite-stacking` cho hiệu ứng giả 3D đẹp nhất, xoay cực mượt không bao giờ bị nháy điểm ảnh!
- **Prompt 3A (Trụ Hỏa Long 4-view cho `sprite-stacking`):**  
  `generate image follow this prompt, no refine: "Cute chunky miniature voxel-ready pixel art orthographic sheet of a round fantasy Fire Dragon Tower, strictly ONE horizontal row of 4 evenly spaced orthographic views from left to right: TOP view, SIDE view (facing right), FRONT view, BACK view. Thick rounded stone bricks, cozy brass battlements, bright glowing yellow-orange flame orb on top. Toy-like miniature diorama proportions, thick solid shapes with zero thin antennas, clean cohesive 24-color palette, flat solid pure magenta background #FF00FF, zero ground shadows, zero labels."`
- **Prompt 3B (4 Icon 5×5 dạng lưới 2×2):**  
  `generate image follow this prompt, no refine: "2x2 grid of 4 chunky miniature pixel art icons with wide flat magenta #FF00FF spacing, toy-like cozy fantasy voxel-inspired colors, soft warm highlights and crisp dark outlines: top-left chunky layered pine tree, top-right stacked smooth quarry boulders, bottom-left thick gleaming gold coin, bottom-right chunky blacksmith anvil and mallet. Pure #FF00FF background, no text, no borders."`

---

### STYLE 4 — High-Contrast Tactical Retro *(Sắc lạnh, dễ đồng bộ xuyên suốt cả 3 Quốc gia Fantasy / Steampunk / Sci-Fi)*
- **Cảm giác:** Kiểu *Into the Breach × Advance Wars* — sắc nét, hình khối mạnh mẽ, đặc biệt lợi thế khi anh mở rộng sang Quốc gia 2 (**Steampunk**) và Quốc gia 3 (**Sci-Fi**) vì cả 3 nhìn vẫn chung một vũ trụ!
- **Prompt 4A (Trụ Hỏa Long 4-view cho `sprite-stacking`):**  
  `generate image follow this prompt, no refine: "High-contrast tactical retro pixel art orthographic sheet of a fortified Flame Turret Tower, strictly ONE horizontal row of 4 evenly spaced orthographic views from left to right: TOP view, SIDE view (facing right), FRONT view, BACK view. Armored octagonal stone-and-iron turret base with clean geometric gold plating and vivid orange plasma-fire core on top. Into the Breach and Advance Wars crisp pixel art clarity, limited 24-color palette, thick clean silhouettes, flat solid pure magenta #FF00FF background, no shadows, no text."`
- **Prompt 4B (4 Icon 5×5 dạng lưới 2×2):**  
  `generate image follow this prompt, no refine: "2x2 grid of 4 high-contrast tactical retro pixel art resource icons on flat solid magenta #FF00FF background, Into the Breach and Advance Wars sharp geometric pixel clarity, crisp black outlines: top-left stylized geometric pine forest, top-right cut mineral stone blocks, bottom-left bold faceted gold coin, bottom-right tactical steel anvil and hammer. Zero text, zero frames, zero shadows."`

---

## 3. Checklist Toàn Bộ 57 Assets Cho MVP (Quốc Gia 1: *Vương Quốc Aethel*)

> **Mẹo tiết kiệm 4× thời gian gen:** Với **Icon 5×5, Items, Ngọc**, ta luôn gom **4 icon vào 1 tấm lưới 2×2** khi chạy `codex-imagen` (vừa nhanh, vừa đồng nhất ánh sáng/nét vẽ), sau đó script trên máy ảo này sẽ tự động cắt thành 4 file `32×32 PNG` riêng biệt!

### ĐỢT 1 — CORE PLAYABLE (26 Assets tối thiểu để dựng bản Web MVP chơi được Kỳ 1–2)

| # | Trạng thái | Tên file chuẩn (`res://assets/...`) | Đối tượng | Phương pháp Gen | Ghi chú Batch |
| :---: | :---: | :--- | :--- | :---: | :--- |
| 1 | `[x]` | `towers/aethel_archer_star1.png` | Tháp Cung Thủ (`48×48`) | **Pure 2D Pixel (`48×48`)** | Đã xuất & kiểm duyệt |
| 2 | `[x]` | `towers/aethel_catapult_star1.png` | Pháo Đá (`48×48`) | **Pure 2D Pixel (`48×48`)** | Đã xuất & kiểm duyệt |
| 3 | `[x]` | `towers/aethel_mage_star1.png` | Tháp Phép (`48×48`) | **Pure 2D Pixel (`48×48`)** | Đã xuất & kiểm duyệt |
| 4 | `[x]` | `towers/aethel_barracks_star1.png` | Doanh Trại Lính (`48×48`) | **Pure 2D Pixel (`48×48`)** | Đã xuất & kiểm duyệt |
| 5 | `[x]` | `towers/aethel_dragon_spire_star1.png` | Hỏa Long Tháp *(Nâng cao)* | **Pure 2D Pixel (`48×48`)** | Đã xuất & kiểm duyệt |
| 6 | `[x]` | `towers/aethel_frost_obelisk_star1.png` | Băng Phong Đài *(Nâng cao)* | **Pure 2D Pixel (`48×48`)** | Đã xuất & kiểm duyệt |
| 7 | `[x]` | `heroes/aethel_hero_vanguard.png` | Hero 1: Kỵ Sĩ Thành Chủ (+ `aethel_soldier.png`) | **Pure 2D Pixel (`32×32`)** | Đã xuất & kiểm duyệt |
| 8 | `[x]` | `heroes/aethel_hero_lyra.png` | Hero 2: Cung Thần Lyra | **Pure 2D Pixel (`32×32`)** | Đã xuất & kiểm duyệt |
| 9 | `[x]` | `enemies/enemy_goblin.png` | Quái 1: Goblin Đạo Chích | **Pure 2D Pixel (`32×32`)** | Đã xuất & kiểm duyệt |
| 10 | `[x]` | `enemies/enemy_rebel.png` | Quái 2: Bộ Binh Phản Loạn | **Pure 2D Pixel (`32×32`)** | Đã xuất & kiểm duyệt |
| 11 | `[x]` | `enemies/enemy_bat_rider.png` | Quái 3: Kỵ Sĩ Dơi *(Bay)* | **Pure 2D Pixel (`32×32`)** | Đã xuất & kiểm duyệt |
| 12 | `[x]` | `enemies/enemy_iron_knight.png` | Quái 4: Chiến Binh Giáp Sắt | **Pure 2D Pixel (`32×32`)** | Đã xuất & kiểm duyệt |
| 13–16 | `[x]` | `symbols/sym_forest.png`, `sym_quarry.png`, `sym_coin.png`, `sym_blacksmith.png` | 4 Symbol Starter đầu tiên | **2D Pixel (`32×32`)** | Đã xuất & kiểm duyệt |
| 17–20 | `[x]` | `symbols/sym_mana.png`, `sym_lumberjack.png`, `sym_peasant.png`, `sym_bp_dragon.png` | 4 Symbol Starter/Core | **2D Pixel (`32×32`)** | Đã xuất & kiểm duyệt |
| 21–23 | `[x]` | `gems/gem_fire.png`, `gem_ice.png`, `gem_lightning.png` | 3 Ngọc Thuộc tính đầu | **2D Pixel (`32×32`)** | Đã xuất & kiểm duyệt |
| 24 | `[x]` | `env/aethel_citadel_gate.png` | Cổng Thành Trì Aethel | **Pure 2D Pixel (`64×64`)** | Đã xuất & kiểm duyệt |
| 25 | `[x]` | `env/aethel_portal.png` | Cổng Xâm Lược Quái | **Pure 2D Pixel (`48×48`)** | Đã xuất & kiểm duyệt |
| 26 | `[x]` | `env/aethel_battlefield_plate.png` | Bản đồ nền Hi-Bit (`420×220`) | **Agent Sprite Forge (`hibit_plate`)** | Đã xuất & kiểm duyệt |

---

### ĐỢT 2 — FULL QUỐC GIA 1 (Kỳ 1 → Kỳ 6 + Boss — Cập nhật trạng thái)

| # | Trạng thái | Tên file chuẩn (`res://assets/...`) | Đối tượng | Phương pháp Gen | Ghi chú Batch |
| :---: | :---: | :--- | :--- | :---: | :--- |
| 27–29 | `[x]` | `towers/aethel_storm_pylon_star1.png`, `aethel_tax_bastion_star1.png`, `aethel_paladin_keep_star1.png` | 3 Trụ Nâng Cao còn lại | **Pure 2D Pixel (`48×48`)** | Đã xuất & kiểm duyệt |
| 30–35 | `[ ]` | `towers/*_star2.png`, `*_star3.png` *(nhóm Trụ chính)* | Biến thể hình dáng `★2 / ★3` | **Img2Img (`-i star1.png`)** | Hiện MVP hiển thị hào quang sao trên canvas; gen sprite riêng ở đợt polish |
| 36–37 | `[x]` | `heroes/aethel_hero_sol.png`, `aethel_hero_rogue.png` | Hero 3 (Pháp Sư Sol) & Hero 4 (Thương Nhân) | **2D Pixel (`32×32`)** | Đã xuất & kiểm duyệt |
| 38 | `[x]` | `enemies/enemy_dark_mage.png` | Quái 5: Pháp Sư Hắc Ám | **2D Pixel (`32×32`)** | Đã xuất & kiểm duyệt |
| 39 | `[x]` | `enemies/enemy_battering_ram.png` | Quái 6: Xe Phá Thành *(Ram)* | **Pure 2D Pixel (`48×48`)** | Đã xuất & kiểm duyệt |
| 40 | `[x]` | `enemies/enemy_boss_orc.png` | **BOSS 1 (Kỳ 3): Tướng Quân Orc** | **2D Pixel (`64×64`)** | Đã xuất & kiểm duyệt |
| 41 | `[x]` | `enemies/enemy_boss_dragon.png` | **BOSS 2 (Kỳ 6): Rồng Công Thành** | **2D Pixel (`64×64`)** | Đã xuất & kiểm duyệt |
| 42–45 | `[x]` | `symbols/sym_arcanist.png`, `sym_merchant.png`, `sym_treasury.png`, `sym_workshop.png` | 4 Symbol mở rộng nhóm 1 | **2D Pixel (`32×32`)** | Đã xuất & kiểm duyệt |
| 46–49 | `[x]` | `symbols/sym_chest.png`, `sym_tax_collector.png`, `sym_bp_frost.png`, `sym_hero_scroll.png` | 4 Symbol mở rộng nhóm 2 (+ `sym_sapling`, `sym_ancient_forest`, `sym_mine`, `sym_key`, `sym_bp_tax`) | **2D Pixel (`32×32`)** | Tổng **21/21 Symbols** đã xuất đủ! |
| 50–61 | `[ ]` | `items/item_*.png` (12 Items hiện có + Items mới) | Icon Items vòng quay `4×5` | **2D Pixel (`32×32`)** | Chờ chốt danh sách Items mở rộng rồi gen đồng bộ |
| 62–63 | `[x]` | `gems/gem_poison.png`, `gems/gem_light.png` | 2 Ngọc còn lại (`Độc`, `Ánh Sáng`) | **2D Pixel (`32×32`)** | Tổng **5/5 Ngọc** đã xuất đủ! |
| 64 | `[ ]` | `env/aethel_props_sheet.png` | Đạo cụ bản đồ (Cây thông, Cầu đá, Tảng đá, Đế cắm Trụ) | **4-view Stacking / 2D `16×16`** | **1 tấm 2×2** |

---

### ĐỢT 2.5 — MVP CHẶNG 1 HORDE SIEGE & SPRITE-SHEET HOẠT HÌNH (*Agent Sprite Forge* · `Style 1`)

| # | Trạng thái | Tên file chuẩn (`approved_assets/aethel/` & `web/public/assets/`) | Đối tượng | Phương pháp Gen |
| :---: | :---: | :--- | :--- | :---: |
| 65 | `[x]` | `env/aethel_horde_map1_plate.png` | Bản đồ nền Horde Siege Map 1 (`420×220`) | **Agent Sprite Forge (`hibit_plate`)** |
| 66–69 | `[x]` | `env/wall_wood.png`, `wall_stone.png`, `wall_steel.png`, `wall_breach.png` | Tường Thành 3 cấp (`★1–★3`) + Tường vỡ (`48×48`) | **2D Pixel `2×2`** |
| 70–74 | `[x]` | `forts/fort_barricade.png`, `fort_oil_trench.png`, `fort_trap.png`, `fort_repair_post.png`, `fort_beacon.png` | 5 Công sự phụ trợ (`32×32`) | **2D Pixel `2×2`** |
| 75–79 | `[x]` | `spec/spec_fire.png`, `spec_frost.png`, `spec_storm.png`, `spec_aegis.png`, `spec_royal.png` | 5 Vật Liệu Đặc Biệt `SpecMat` (`32×32`) | **2D Pixel `2×2`** |
| 80–81 | `[x]` | `heroes/aethel_hero_bram.png`, `aethel_hero_seraphina.png` | 2 Auto-Hero mới (`Bram VR`, `Seraphina L` · `32×32`) | **2D Pixel `2×2`** |
| 82–89 | `[x]` | `symbols/sym_miner.png`, `sym_wall_mason.png`, `sym_sunstone.png`, `sym_refinery.png`, `sym_forester.png`, `sym_bronze_arrow.png`, `sym_war_drum.png`, `sym_dove.png` | 8 Symbol cốt lõi Chặng 1 (`32×32`) | **2D Pixel `2×2`** |
| 90–93 | `[x]` | `heroes/aethel_hero_vanguard_sheet.{png,gif,json}`, `aethel_hero_lyra_sheet.{png,gif,json}`, `enemies/enemy_goblin_sheet.{png,gif,json}`, `enemy_bat_rider_sheet.{png,gif,json}` | **4 Sprite-Sheet 4-Frame (`128×32`: `Idle / Walk / Attack / Skill-Hit` + GIF + JSON)** | **Agent Sprite Forge + `tools/slice_anim_sheet.py`** |

> *Mở rộng Chặng 2:* Dùng cùng script `tools/slice_anim_sheet.py` để gen tiếp Sprite-Sheet `128×32` cho 4 Hero còn lại (`Sol, Rogue, Bram, Seraphina`) & các quái Flood lớn (`Iron Knight, Dark Mage, Ram, Boss`).

---

### ĐỢT 3 — MỞ RỘNG QUỐC GIA 2 & 3 *(Thực hiện sau khi Web MVP Quốc gia 1 đã chạy mượt)*
- **Quốc gia 2 (*Liên Minh Bánh Răng* — Steampunk):** Thay 9 Trụ (4-view Stacking đồng thau/hơi nước), 4 Hero, 8 Symbol tài nguyên (`Than / Thép / Điện`), Cổng Pháo Đài (~22 tấm).
- **Quốc gia 3 (*Đô Thị Tân Kỷ Nguyên* — Sci-Fi):** Thay 9 Trụ (4-view Stacking neon `--emissive`), 4 Mech Hero, 8 Symbol (`Quặng / Vi mạch / Lõi`), Cổng Đô Thị (~22 tấm).

---

## 4. Tổng Số Lần Chạy `codex-imagen` Thực Tế Cho Trọn Bộ MVP
Nhờ gom 4 icon/tấm (`2×2 grid`):
- **Thử nghiệm chọn Style:** `4–8 tấm` (chọn 2–4 Style anh thích nhất ở Mục 2).
- **Toàn bộ Đợt 1 (Chạy được bản MVP chơi thật!):** Chỉ cần **`~14 lệnh chạy codex-imagen`**!
- **Toàn bộ Đợt 2 (Full 6 Kỳ + 2 Boss + 12 Items + 16 Symbols):** Thêm **`~16 lệnh chạy codex-imagen`**!
