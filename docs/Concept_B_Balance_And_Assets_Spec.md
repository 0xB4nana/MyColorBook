# SPIN OF THE CITY LORD — Quy Chuẩn Asset Pixel Art & Bảng Chỉ Số Cân Bằng (Combat Balance Spec)

> **Phiên bản:** v2.9 (Đã quy hoạch **16 ô `L1` sát Tường + 16 ô `L3` Thành**, thêm **Archery Range & Builder Guild + Outer Stone Wall**, nhân đôi **Quái & Vàng `×2`**, kèm Simulator cân bằng `economy_balance_sim.gd`)  
> **Đồng bộ với:** `Concept_B_CityLord_GDD.md` (`v2.9` · Quốc gia 1 MVP: *Vương Quốc Aethel* + Khung chuẩn cho *Steampunk* & *Sci-Fi*)

---

## 1. Quy Chuẩn Asset Pixel Art & Asset Manifest (Web MVP → Godot 4)

### 1.1. Kích thước Gốc & Quy tắc Render
- **Chế độ lọc ảnh:** Bắt buộc **`Nearest Neighbor`** (`image-rendering: pixelated` trên Web; `Texture Filter: Nearest` trên Godot 4) — không làm mờ pixel, scale theo bội số nguyên (`2×`, `3×`).
- **Quy chuẩn kích thước theo nhóm đối tượng:**

| Nhóm Asset | Kích thước gốc (px) | Scale hiển thị | Số Frame Animation (MVP) | Ghi chú kỹ thuật |
| :--- | :---: | :---: | :--- | :--- |
| **Tileset Nền & Đường mòn** | `16×16` | `2×` (`32×32`) | Tĩnh (Nước/Cổng Quái: `4f`, 6 FPS) | Hỗ trợ Autotile (Terrain Set) trong Godot 4 `TileMapLayer` |
| **Trụ (Cơ bản & Nâng cao)** | `32×32` | `2×` (`64×64`) | `1f` Idle mỗi cấp (`★1/★2/★3`) + `2f` Bắn (recoil/flash) | Ngọc Thuộc tính gắn dạng **Overlay Layer `12×12`** trên đỉnh tháp |
| **Hero Thủ Thành** | `32×32` | `2×` (`64×64`) | `4f` Idle · `4f` Walk · `4f` Attack · `4f` Skill · `2f` Ngất | Dùng `flip_h` lật trái/phải theo mục tiêu; hiện vòng hồi sinh khi Ngất |
| **Quái Thường (6 loại)** | `32×32` | `2×` (`64×64`) | `4f` Walk/Fly · `2f` Hit/Die | Thanh HP mini vẽ bằng code (`20×4 px`) ngay phía trên sprite |
| **Boss Công Thành (2 loại)** | `64×64` | `2×` (`128×128`) | `4f` Walk · `4f` Skill · `3f` Death | Kèm hiệu ứng rung màn hình + thanh HP Boss trên Top HUD |
| **Đạn & Hiệu ứng VFX** | `16×16` (VFX `32×32`) | `2×` | `3–4f` Nổ / Cháy / Sét / Băng | Tách riêng màu theo 5 Nguyên tố để dễ đọc trong hỗn chiến |
| **Icon Symbol 5×5 & Items** | `32×32` | `1.5×–2×` | Tĩnh sắc nét (hiệu ứng nhún/phát sáng bằng Tween) | Viền tối `1px` bên ngoài để nổi bật tuyệt đối trên nền gỗ tủ 5×5 |
| **Khung UI (9-Slice)** | `24×24` (Patch `8px`) | `2×` | Tĩnh | Dùng `NinePatchRect` trên Godot 4 để co giãn khung 35%/65% không vỡ nét |

### 1.2. Chiến lược Palette 3 Quốc Gia (32 Màu / Quốc Gia)
- **Vương Quốc Aethel (Fantasy — MVP):** Xanh lá rừng (`#2B6333`, `#358F4D`), Đá xám ấm (`#64748B`, `#94A3B8`), Gỗ & Vàng Hoàng gia (`#6E5638`, `#E5B553`), Giấy da (`#E5D9BC`), Xanh lam Mana (`#38BDF8`).
- **Liên Minh Bánh Răng (Steampunk — Mở rộng):** Nâu đồng thau (`#8C5A2B`, `#D4A448`), Khói xám thép (`#374151`, `#9CA3AF`), Đỏ cam Lò hơi (`#DC2626`, `#F97316`), Hơi nước trắng xanh (`#CBD5E1`).
- **Đô Thị Tân Kỷ Nguyên (Sci-Fi — Mở rộng):** Xanh đen Đô thị (`#0F172A`, `#1E293B`), Cyan Neon (`#06B6D4`, `#38BDF8`), Tím Plasma (`#7C3AED`, `#C084FC`), Vàng Tín dụng (`#F59E0B`).

### 1.3. Asset Manifest Chuẩn (Thay 1:1 từ Web Procedural sang Godot PNG)
Web MVP sẽ dựng sẵn bộ renderer vẽ pixel procedural theo đúng `assetKey` dưới đây; khi port sang **Godot 4**, họa sĩ chỉ cần xuất file `.png` đặt đúng tên vào `res://assets/` là tự khớp 100%:

| Thư mục Godot (`res://assets/`) | Quy tắc đặt tên file chuẩn | Ví dụ cụ thể (Quốc gia 1 — Aethel) |
| :--- | :--- | :--- |
| `sprites/towers/` | `{faction}_{tower_id}_star{1..3}.png` | `aethel_archer_star1.png`, `aethel_dragon_spire_star2.png` |
| `sprites/heroes/` | `{faction}_hero_{hero_id}_sheet.png` | `aethel_hero_vanguard_sheet.png`, `aethel_hero_lyra_sheet.png` |
| `sprites/enemies/` | `enemy_{enemy_id}_sheet.png` | `enemy_goblin_sheet.png`, `enemy_boss_dragon_sheet.png` |
| `sprites/symbols/` | `sym_{symbol_id}.png` | `sym_forest.png`, `sym_blacksmith.png`, `sym_bp_dragon.png` |
| `sprites/items/` | `item_{item_id}.png` | `item_golden_gear.png`, `item_royal_seal.png`, `item_silver_dice.png` |
| `sprites/gems/` | `gem_{element}.png` | `gem_fire.png`, `gem_ice.png`, `gem_lightning.png`, `gem_poison.png`, `gem_light.png` |
| `sprites/ui/` | `ui_{part}_9slice.png` | `ui_panel_wood_9slice.png`, `ui_lever_sheet.png`, `ui_tab_parchment.png` |
| `audio/sfx/` | `sfx_{event}.wav` | `sfx_lever_pull.wav`, `sfx_synergy_ding.wav`, `sfx_merge_burst.wav` |

---

## 2. Công Thức Sát Thương, Khắc Chế & Phản Ứng Nguyên Tố

### 2.1. Công thức Tính Sát Thương Cốt Lõi
Mọi đòn đánh của Trụ và Hero đều đi qua cùng một bộ tính toán deterministic:

- **Sát thương Vật lý (`PHYS`):** `FinalDMG = ATK × (100 / (100 + EffectiveArmor)) × ElementMult × CritMult`  
  *(Ví dụ: Quái Giáp `100` giảm `50%` sát thương vật lý; Giáp `150` giảm `60%` — không bao giờ tụt về 0 gây ức chế).*
- **Sát thương Phép (`MAGIC`):** `FinalDMG = ATK × (100 / (100 + MagicRes)) × ElementMult × CritMult`  
  *(Xuyên hoàn toàn Giáp Vật lý!).*
- **Sát thương Chuẩn (`TRUE`):** `FinalDMG = RawValue` *(Bỏ qua mọi Giáp & Kháng Phép — dùng cho Độc `%MaxHP` và chiêu đặc biệt).*
- **Chí mạng (Crit):** Hệ số mặc định `CritMult = 1.6×` (cơ bản `5%`, tăng thêm `+20%` khi gắn **Ngọc Ánh Sáng**).
- **Hệ số Cấp Sao (Star Scaling):**
  - `★1`: `1.00×` chỉ số gốc (`1` ô gắn Ngọc Thuộc tính).
  - `★2`: **`1.75×`** chỉ số gốc (`2` ô gắn Ngọc Thuộc tính — **mở khóa Phản ứng Nguyên tố!**).
  - `★3`: **`2.80×`** chỉ số gốc (`2` ô gắn Ngọc + **Mở khóa Nội tại Đỉnh**).

### 2.2. Ma Trận Khắc Chế 5 Ngọc Thuộc Tính (Elemental Counters)

| Ngọc Thuộc Tính | Giá Shop | Hiệu ứng cơ bản lên đòn đánh | Khắc chế mạnh (`×1.25 DMG`) | Bị kháng nhẹ (`×0.85 DMG`) |
| :--- | :---: | :--- | :--- | :--- |
| **🔥 Lửa (`FIRE`)** | `20G` | Thiêu đốt **+30% ATK** trong `3.0s` (DoT) & nổ nhẹ `25% ATK` khi mục tiêu chết. | Quái Bầy đông / Da mềm (`Goblin`, `Phản loạn`) | Boss Rồng Lửa |
| **❄️ Băng (`ICE`)** | `20G` | **Làm chậm `35%`** tốc chạy trong `2.5s` (cộng dồn tới đóng băng `0.8s` mỗi 5 đòn). | Quái Nhanh & Xe Công Thành (`Goblin`, `Xe Phá Thành`) | Quái hệ Băng (Mở rộng) |
| **⚡ Sét (`LIGHTNING`)** | `20G` | Mỗi đòn thứ `3` phóng tia sét **nảy qua `3` mục tiêu** gần nhất gây `60% ATK` (`MAGIC`). | **Quái Bay (`Flying`)** & **Giáp Sắt (`Armored`)** | Pháp Sư Kháng Phép |
| **☠️ Độc (`POISON`)** | `22G` | **Trừ `30% Armor`** trong `4.0s` + đốt **`2% MaxHP/giây`** (`TRUE DMG`, tối đa `40/s` lên Boss). | **Boss & Quái Giáp Dày** (`Giáp Sắt`, `Xe Phá Thành`, `Boss`) | Quái Máu giấy (độc chưa kịp tích) |
| **✨ Ánh Sáng (`LIGHT`)** | `24G` | **`+20%` Chí mạng**, **giảm `60%` hồi máu** của mục tiêu, và kết liễu rơi thêm **`+2 Gold`**! | **Pháp Sư Hắc Ám** (Hồi máu) & Tướng Địch | Không có điểm yếu |

### 2.3. 6 Phản Ứng Nguyên Tố (Elemental Reactions — Khi Trụ/Hero `★2+` gắn 2 Ngọc khác loại)

> Mỗi mục tiêu có **Cooldown Phản ứng riêng `1.5s`** để tránh kích hoạt vô hạn từ các trụ tốc đánh siêu cao, giữ số liệu luôn cân bằng và dễ đọc hiệu ứng trên chiến trường!

| Cặp Ngọc Khảm | Tên Phản Ứng | Hiệu ứng Bùng nổ (CD `1.5s` / mục tiêu) | Mục đích Build |
| :--- | :--- | :--- | :--- |
| **🔥 Lửa + ❄️ Băng** | **Sốc Nhiệt (Melt)** | Nổ sát thương tức thì **`×1.50` đòn kích hoạt** (tăng mạnh DPS đơn mục tiêu) & xóa làm chậm. | Dứt điểm nhanh mục tiêu máu cao / Mini-Boss. |
| **❄️ Băng + ⚡ Sét** | **Siêu Dẫn (Superconduct)** | Gây nổ băng điện AoE (`50% ATK` `MAGIC`), **trừ `40% Armor`** & làm chậm `25%` trong `3s`. | Combo quốc dân mở giáp cho Trụ Cung & Pháo! |
| **🔥 Lửa + ☠️ Độc** | **Khí Nổ (Combustion)** | Kích nổ đám mây độc AoE gây **`120% ATK`** + lan toàn bộ thời gian Độc sang 3 quái kề bên! | Quét sạch bầy quái đông cực nhanh. |
| **⚡ Sét + ☠️ Độc** | **Ăn Mòn Chuỗi (Corrosive Arc)** | Tia sét nảy mang theo hiệu ứng **trừ `30% Armor`** lên cả 3 mục tiêu trúng sét! | Trị các đoàn quái Giáp Sắt & Xe Phá Thành đi nối đuôi. |
| **✨ Ánh Sáng + 🔥 Lửa** | **Thánh Hỏa (Solar Flare)** | Chí mạng thiêu đốt thành **`TRUE DMG`** (`+45% ATK`) và **mù mắt** làm giảm `30%` sát thương quái đánh vào Hero. | Hỗ trợ Hero đứng chặn Boss không bị sốc chết. |
| **✨ Ánh Sáng + ❄️ Băng** | **Giam Cầm Pha Lê (Prism Freeze)** | **Đóng băng cứng `1.4s`** mục tiêu; nếu mục tiêu chết trong lúc đóng băng rơi thêm **`+3 Gold`**! | Build vừa khống chế tuyệt đối vừa "in tiền" nộp Tax. |

---

## 3. Bảng Chỉ Số Chi Tiết — Trụ (Quốc Gia 1: *Vương Quốc Aethel*)

### 3.1. 4 Trụ Cơ Bản (Xây & Nâng cấp `★1 → ★2 → ★3` bằng Tài nguyên `Gỗ / Đá / Mana`)

| Trụ Cơ Bản | Hệ DMG | Bắn Bay | Chỉ số `★1` *(ATK / ASPD / Range)* | Chỉ số `★2` *(Nâng cấp)* | Chỉ số `★3` *(Nâng cấp + Nội tại Đỉnh)* | Giá Bán Tháo 50% (`★1/★2/★3`) |
| :--- | :---: | :---: | :--- | :--- | :--- | :---: |
| **1. Tháp Cung Thủ** | `PHYS` | Có | `18 ATK · 1.30/s` · Tầm **`2.00` ô** (`1.70` ô Đêm) · Giá: `6G + 4🪵` | `31.5 ATK · 1.30/s` · Nâng: `12G + 6🪵 + 2🪨` | `50.4 ATK · 1.30/s` · Nâng: `24G + 10🪵 + 4🪨 + 1 Spec` · **Nội tại:** Phát thứ 4 bắn `2` mũi tên | `50%` |
| **2. Pháo Đá** | `PHYS` (AoE `68px`) | Không | `32 ATK · 0.58/s` · Tầm **`2.00` ô** (`1.70` ô Đêm) · Giá: `8G + 3🪵 + 4🪨` | `56 ATK · 0.58/s` · Nâng: `14G + 4🪵 + 6🪨` | `89.6 ATK · 0.58/s` · Nâng: `26G + 6🪵 + 10🪨 + 1 Spec` · **Nội tại:** Gây choáng nhẹ `0.45s` | `50%` |
| **3. Tháp Phép** | `MAGIC` (`LIGHT`) | Có | `24 ATK · 0.90/s` · Tầm **`1.50` ô** *(Giữ tầm Đêm)* · Giá: `8G + 2🪨 + 4💎` | `42 ATK · 0.90/s` · Nâng: `14G + 3🪨 + 6💎` | `67.2 ATK · 0.90/s` · Nâng: `26G + 5🪨 + 10💎 + 1 Spec` · **Nội tại:** Trừ `MagicRes` | `50%` |
| **4. Doanh Trại Lính (`L3`)** | `PHYS` (Chặn) | Không | Triệu hồi **2 Footmen** (`140 HP · 12 ATK · Spd 82`) · Tầm tuần tra **`0.50` ô** (`1.00` ô rượt) · Giá: `8G + 3🪵 + 3🪨` | **2 Footmen `★2`** (`245 HP · 21 ATK`) · Nâng: `14G + 5🪵 + 5🪨` | **3 Knights `★3`** (`392 HP · 33.6 ATK`) · Nâng: `26G + 8🪵 + 8🪨 + 1 Spec` · **Nội tại:** Phản `20%` sát thương | `50%` |
| **5. Nhà Cung (`Archery Range` · `L3`)** | `PHYS` | **Có** | Triệu hồi **2 Garrison Archers** (`100 HP · 13 ATK · 1.35/s`) bắn Ground & Bay · Tầm **`1.80` ô** · Giá: `8G + 4🪵 + 2🪨` | **2 Archers `★2`** (`175 HP · 22.8 ATK`) · Nâng: `14G + 6🪵 + 4🪨` | **3 Archers `★3`** (`280 HP · 36.4 ATK`) · Nâng: `24G + 10🪵 + 6🪨 + 1 Spec` | `50%` |
| **6. Xưởng Công Binh (`Builder Guild` · `L3`)** | `LIGHT` (Hỗ trợ) | Không | **+1 Royal Builder** khi hoàn tất & `+20%` tốc độ Xây/Sửa toàn bản đồ · Giá: `12G + 5🪵 + 4🪨` | **`+35%`** tốc độ Xây/Sửa · Nâng: `20G + 8🪵 + 6🪨` | **`+50%`** tốc độ Xây/Sửa · Nâng: `32G + 12🪵 + 10🪨 + 1 Spec` | `50%` |

### 3.2. 5 Trụ Nâng Cao (Chế tạo / Quay từ Máy 4×5 · Merge `★1+★1→★2`, `★2+★2→★3`)

| Trụ Nâng Cao | Hệ DMG | Bắn Bay | Chỉ số `★1` *(ATK / ASPD / Tầm Ô `12×12`)* | Cơ chế đặc biệt & Tương tác Ban Đêm | Giá Bán Tháo 50% |
| :--- | :---: | :---: | :--- | :--- | :---: |
| **1. Hỏa Long Tháp** | `MAGIC` (`FIRE`, AoE `70px`) | Có | `28 ATK · 0.85/s` · Tầm **`1.60` ô** *(Giữ tầm Đêm)* | Phun cầu lửa + Thiêu đốt 3s. Ban Đêm giữ nguyên `1.60` ô & tăng `+20%` sát thương Lửa. | `50%` |
| **2. Băng Phong Đài** | `MAGIC` (`ICE`, AoE `85px`) | Có | `16 ATK · 0.95/s` · Tầm **`1.25` ô** (`1.06` ô Đêm) | Vòng băng làm chậm `-35%` + đóng băng. **`★3`:** Quái đóng băng chịu thêm `+35%` mọi sát thương! | `50%` |
| **3. Lôi Đài Thiên Phạt** | `MAGIC` (`LIGHTNING`, Chain) | Có | `28 ATK · 1.00/s` · Tầm **`1.85` ô** (`1.57` ô Đêm) | Phóng sét nảy `4` mục tiêu (tầm nảy tối đa **`1.15` ô**), mỗi cú nảy `+15% DMG`. **`★3`:** Choáng `0.8s`! | `50%` |
| **4. Tháp Thu Thuế** | `PHYS` (`LIGHT`) | Có | `22 ATK · 1.45/s` · Tầm **`1.75` ô** *(Giữ tầm Đêm)* | Mọi quái bị kết liễu bởi tháp rơi thêm **`+50% / +75% / +100% Vàng`**; giữ nguyên tầm ban đêm. | `50%` |
| **5. Đài Vệ Binh Hoàng Gia** | `PHYS` (`LIGHT`, Chặn) | Không | Triệu hồi **2 Royal Guards** (`210 HP · 18 ATK`) · Tầm **`0.85` ô** | Hồi `+2% HP/s` cho Tường gần nhất; Vệ Binh phản `20%` sát thương & tuần tra trong `1.20` ô. | `50%` |

---

## 4. Bảng Chỉ Số Chi Tiết — 4 Hero (Hồi Sinh 12s & Merge 2 Thẻ)

- **Luật Hồi sinh Hero (Chuẩn *Kingdom Rush*):** Khi Hero tụt về `0 HP` giữa Wave, Hero không mất vĩnh viễn mà rơi vào trạng thái **Ngất (Downed)** tại chỗ và tự **Hồi sinh 100% HP sau `12 giây`** (`★3` rút còn `9 giây`). Kết thúc Wave toàn bộ Hero tự đầy 100% HP ngay lập tức.
- **Chiêu mộ & Merge:** Mua ở Shop hoặc quay ra từ ô `Lệnh Chiêu Mộ Hero` trên lưới 5×5; kéo **2 Hero giống nhau cùng cấp** để Merge `★1 → ★2 (×1.75)` → `★3 (×2.80)`!

| Hero | Giá Shop (`★1`) | Chỉ số `★1` *(HP / ATK / ASPD / Armor / Block)* | Active Skill *(Cooldown)* | Nội tại khi đạt `★3` | Bán Tháo 50% (`★1/★2/★3`) |
| :--- | :---: | :--- | :--- | :--- | :---: |
| **1. Kỵ Sĩ Thành Chủ** *(Lord Vanguard)* | Khởi đầu / `24G` | `200 HP · 16 ATK · 1.0/s · 45 Armor · Chặn 3 quái` | **Khiên Hoàng Gia (`CD 14s`):** Bất tử `3.0s`, khiêu khích quái trong `90px` & làm choáng `1.5s`. | Khi bật Khiên Hoàng Gia, phản `60%` sát thương nhận vào xung quanh. | `12G / 28G / 64G` |
| **2. Cung Thần Lyra** *(Ranger)* | `26G` | `115 HP · 24 ATK · 1.35/s · 10 Armor · Tầm 170px (Bắn Bay)` | **Mưa Tên (`CD 13s`):** Bắn `12` mũi tên vào vùng `85px` (mỗi mũi `75% ATK`, ưu tiên quái Bay). | Đòn thường xuyên thẳng qua `2` mục tiêu trên 1 đường thẳng. | `13G / 30G / 68G` |
| **3. Pháp Sư Sol** *(Archmage)* | `28G` | `105 HP · 28 ATK (MAGIC) · 0.95/s · 10 Armor · Tầm 160px` | **Thiên Thạch Băng Hỏa (`CD 15s`):** Nổ `220% ATK` (`MAGIC`) vùng `95px` + đóng băng `2.2s`. | Mọi đòn thường tự kích hoạt ngẫu nhiên `Lửa` hoặc `Băng` miễn phí! | `14G / 32G / 72G` |
| **4. Thương Nhân Chiến Binh** *(Gilded Rogue)* | `25G` | `135 HP · 26 ATK · 1.45/s · 20 Armor · Chặn 1 quái` | **Đoạt Bảo (`CD 12s`):** Đâm chí mạng `280% ATK`; nếu mục tiêu chết trong `3s` → **rơi thêm `+12 Gold`** (`★3`: `+24 Gold`)! | Mỗi đòn chí mạng (25% sẵn có) đánh rơi ngay `+1 Gold`! | `13G / 30G / 68G` |

---

## 5. Bảng Chỉ Số Quái Vật (6 Quái + 2 Boss) & Đường Cong Scale Kỳ 1 → Kỳ 6

### 5.1. Chỉ số Gốc (Base Stats ở Kỳ 1)

| Loại Quái | Kỳ xuất hiện | Base HP | Speed *(px/s)* | Armor / MagicRes | Bay | Phạt City HP | Gold Drop | Điểm yếu / Cách trị |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **1. Goblin Đạo Chích** | Kỳ 1+ | `38` | `68` *(Nhanh)* | `0 / 0` | Không | `-1` | `+2G` | Pháo Đá, Lửa, Băng |
| **2. Bộ Binh Phản Loạn** | Kỳ 1+ | `75` | `46` *(Vừa)* | `25 / 0` | Không | `-1` | `+3G` | Tháp Cung, Doanh Trại |
| **3. Kỵ Sĩ Dơi (Flying)** | Kỳ 2+ | `60` | `64` *(Nhanh)* | `0 / 10` | **Có** | `-1` | `+4G` | **Tháp Cung, Sét (`×1.25`), Cung Thần** |
| **4. Chiến Binh Giáp Sắt** | Kỳ 2+ | `155` | `34` *(Chậm)* | **`120`** / `0` | Không | `-2` | `+6G` | **Tháp Phép (`MAGIC`), Ngọc Độc, Siêu Dẫn** |
| **5. Pháp Sư Hắc Ám** | Kỳ 3+ | `110` | `44` *(Vừa)* | `15` / **`100`** | Không | `-1` | `+7G` | **Tháp Cung (`PHYS`), Ngọc Ánh Sáng (chặn hồi máu `12 HP/s`)** |
| **6. Xe Phá Thành (Ram)** | Kỳ 4+ | `320` | `26` *(Rất chậm)* | `80 / 40` | Không | **`-3`** | `+12G` | **Ngọc Băng + Ngọc Độc (`%MaxHP`), Pháo Đá** |
| **BOSS 1: Tướng Quân Orc** | **Kỳ 3** | `950` *(chốt Kỳ 3)* | `30` | `60 / 30` | Không | **`-5`** | **`+40G` + 1 Ngọc** | Gầm tăng tốc `30%` cho đồng minh & hất tung Hero mỗi `10s` |
| **BOSS 2: Rồng Công Thành** | **Kỳ 6** | `2,600` *(chốt Kỳ 6)* | `28` | `90 / 70` | **Có** | **`-10`** | **Chiến thắng Run!** | Phun lửa khóa 1 Trụ trong `4s` mỗi `9s`; trị bằng **Sét + Độc + Băng + Cung `★3`** |

### 5.2. Đường Cong Tăng Trưởng Theo Kỳ (Wave Scaling — Khớp Tổng Vàng Rơi trong GDD)

Công thức tăng trưởng HP quái thường theo Kỳ `k`: `HP(k) = BaseHP × Mult(k)` (Giáp & Kháng giữ nguyên để không làm hỏng công thức khắc chế, chỉ tăng mật độ quái Giáp/Bay/Phép!):

| Kỳ (Stage) | Hệ số HP (`Mult`) | HP Goblin / Giáp Sắt | Số lượng Quái trong Wave | Thành phần chính | Tổng Vàng Rơi từ Wave |
| :---: | :---: | :---: | :---: | :--- | :---: |
| **Kỳ 1** | `×1.00` | `38` / — | `14` con | 10 Goblin + 4 Phản Loạn | `~32–36 Gold` |
| **Kỳ 2** | `×1.35` | `51` / `209` | `18` con | 8 Goblin + 4 Phản Loạn + 4 Dơi Bay + 2 Giáp Sắt | `~54–58 Gold` |
| **Kỳ 3 (Boss 1)** | `×1.80` | `68` / `279` | `18` con + **Boss Orc** | Thêm 2 Pháp Sư Hắc Ám + 3 Giáp Sắt + **Tướng Quân Orc (`+40G`)** | `~95–102 Gold` |
| **Kỳ 4** | `×2.35` | `89` / `364` | `24` con | Thêm **2 Xe Phá Thành**, 5 Dơi Bay, 4 Giáp Sắt, 3 Pháp Sư | `~115–122 Gold` |
| **Kỳ 5** | `×3.00` | `114` / `465` | `28` con | 3 Xe Phá Thành, 6 Dơi Bay, 6 Giáp Sắt, 4 Pháp Sư, 9 Goblin/Phản loạn | `~145–155 Gold` |
| **Kỳ 6 (Boss 2)** | `×3.80` | `144` / `589` | `30` con + **Boss Rồng** | Hỗn hợp tinh nhuệ mọi chủng loại + **Rồng Công Thành** | `~190+ Gold` |

---

## 6. Danh Mục Âm Thanh SFX Pixel Chiptune (Web Audio API ↔ Godot 4)

Web App MVP sẽ tổng hợp trọn bộ **12 hiệu ứng SFX Chiptune nhẹ 0 KB** bằng Web Audio API (sau đó thay bằng file `.wav` trong `res://assets/audio/sfx/` trên Godot 4):

| Mã sự kiện (`sfxId`) | Khoảnh khắc kích hoạt | Đặc tả âm thanh |
| :--- | :--- | :--- |
| `lever_pull` | Kéo Cần Gạt 5×5 | Tiếng cơ khí *clack-krrr* trầm + lò xo bật lại |
| `reel_stop` | Từng cột 5×5 dừng | 5 tiếng *tick* ngắn nối tiếp (`40ms`/cột) |
| `synergy_ding` | Nổ chuỗi Synergy trên 5×5 | Nốt chuông vuông 8-bit **tăng dần cao độ** theo từng combo! |
| `card_drop` | Rơi Bản Vẽ Trụ / Hero vào Bench | Tiếng *whoosh + chime* lấp lánh |
| `tower_build` | Xây Trụ Cơ bản / Đặt Trụ | Tiếng búa gỗ + đá *thump-clink* |
| `merge_burst` | Merge lên `★2` / `★3` | Hợp âm arpeggio hoàng kim bùng sáng (`★3` thêm tiếng kèn ngắn) |
| `gem_socket` | Khảm Ngọc Thuộc tính | Tiếng pha lê ngân vang (*crystal shimmer*) |
| `attack_arrow` / `cannon` / `magic` | Trụ bắn đạn | Tách biệt rõ âm thanh vút tên / nổ pháo trầm / tia phép & sét |
| `reaction_proc` | Kích hoạt Phản ứng Nguyên tố | Tiếng nổ năng lượng ngắn đặc trưng theo cặp nguyên tố |
| `coin_drop` | Quái chết rơi Vàng | Tiếng xu kim loại *cling* giòn tan |
| `hero_skill` | Bấm Skill Hero | Tiếng kèn lệnh / khiên va chạm đầy uy lực |
| `tax_paid` / `debt_warn` | Nộp Tax thành công vs Ghi Nợ | Tiếng đóng dấu sáp vui tai vs tiếng chuông cảnh báo trầm nặng |
