# SPIN OF THE CITY LORD (Concept B) — Master Game Design Document (GDD)

> **Phiên bản:** v2.19 (**Auto-Hero Tự Do Toàn Thành (`4/4` Chạy Khắp Thành Chủ & Phòng Thủ `360°`, Rời Hẳn Đỉnh Tường) · Tủ Gamble Header 3 Ô · Đợi Quay Xong Mới Thả Draft Trái → Phải · Khoang Relic Tự Do >8 Ô · Luồng Thuế `Tax → Symbol → Relic` · Lính Đóng Vòng Quanh Nhà**)  
> **Thể loại:** Pixel Art Real-Time Horde Siege Tower Defense (Bàn cờ Isometric 2.5D `12×12` xoay mượt `360°` · 16 ô `L1` bám tường + 16 ô `L3` nội thành + Chu kỳ Ngày/Đêm + Thành Chủ & Tường có Cổng + Đội Builder + Hero & Quái 2.5D) × **Máy Gamble `4×5` (20 ô)** Unlimited Deckbuilder × Auto-Merge `★1→★3` × 3 Quốc Gia  
> **Đồ họa:** Pure 2D Pixel Art (`48×48` Trụ, `64×64` Thành/Boss, `32×32` Icon/Hero/Quái, Style 1 *Crisp 16-bit Medieval Kingdom*) + Hi-Bit Battlefield Plate (`420×220` qua *Agent Sprite Forge*)  
> **Lộ trình kỹ thuật:** Triển khai trực tiếp trên **Godot `4.7.2` (GDScript, Phương án A: Direct Files + CLI Headless, không cần MCP)** tại thư mục `godot/` *(bản `web/` giữ làm prototype tham khảo v1)*  
> **Tài liệu thiết kế chi tiết:** [Deckbuilder, 46 Symbols & 35 Items (`v3.5`)](file:///d:/workspace/PERSONAL/antigraivity/landlord/docs/Concept_B_Slot_Symbols_And_Items_Design.md) · [Tường Thành, Công Sự, 6 Auto-Heroes & Khắc Hệ (`v1.4`)](file:///d:/workspace/PERSONAL/antigraivity/landlord/docs/Concept_B_Combat_Walls_Heroes_And_Counters_Design.md)

---

## 1. Executive Summary & Trụ Cột Thiết Kế

### 1.1. High Concept (Ý tưởng cốt lõi)
Bạn là **Vị Thành Chủ (City Lord)** của một trong **3 Quốc gia** (*Fantasy Vương Quốc*, *Steampunk Pháo Đài*, *Sci-Fi Đô Thị*). Để bảo vệ thành phố khỏi các thế lực âm mưu xâm chiếm, bạn phải đồng thời làm hai việc:
1. **Thủ Thành Horde Siege Real-Time (Flood Đa Hướng + Tường/Trụ Tiêu Hao):** Quái vật không đi theo 1 tuyến đường cố định mà **tràn theo dạng Flood (Horde số lượng lớn)** từ nhiều hướng, trực tiếp công phá **Trụ** và **Tường Thành**. Mọi Trụ & Tường Thành đều là **đơn vị tiêu hao có thanh HP, Giáp, Kháng Phép, Sát thương & Khắc Hệ**, cần được xây, sửa chữa (`Repair`) và nâng cấp liên tục.
2. **Vận Hành Máy Gamble 4×5 Đường Dài (Xuyên Suốt 3 Map × 20–30 Màn):** Tiêu **`1 Vàng`/lượt** (`0G` chống kẹt mềm) để kéo cần gạt quay bảng **`4×5` thuần Icon** (`SlotReelBoard`, cuộn dọc dừng từng cột, **không hiện chữ/số bên dưới icon**) — Deck không bị giới hạn 20 lá (khi `Deck > 20` tự động bốc ngẫu nhiên 20 lá mỗi lần Spin). Khi vượt qua Map 1 → Map 2 → Map 3, **toàn bộ Symbols trong Deck và Items sở hữu được GIỮ NGUYÊN**!

Áp lực tối thượng là **Thuế Thành Phố (Tax)** và **Giới Hạn Lượt Quay (Spin Cap `5/5/6/6/7/7`)**: mỗi kỳ chỉ có số lượt quay hữu hạn và phải tích đủ Vàng nộp Thuế — nếu thiếu, bạn phải **bán tháo Trụ/Hero/Bench giá rẻ (50%)** hoặc **ghi Nợ (+20% lãi)**; trễ quá **3 kỳ liên tiếp** sẽ bị truất ngôi (Game Over)!

### 1.2. Bốn Trụ Cột Gameplay
1. **Tách bạch nhưng liên thông tức thì:** Thủ thành chạy tự nhiên ở nền (*Kingdom Rush*), Máy Quay `4×5` là bảng quản lý bật lên bất cứ lúc nào (có Slow-mo `0.25×` để vừa thấy quái đang áp sát, vừa hồi hộp đọc combo 20 ô).
2. **Kinh tế Deckbuilder sống (Living 4×5 Deck):** Thay vì đốt Vàng vào phí quay leo thang, mỗi lượt quay chỉ tốn `1G` và mở **Post-Spin Draft (chọn 1/3 Symbol nạp vào Deck hoặc Bỏ qua)** — người chơi kiểm soát độ loãng Deck bằng **`✂️ Removal Token`**, tận dụng **phá hủy vĩnh viễn** (*Thợ Rèn đập Quặng/Mana*), **biến hình** (*Mầm Cây → Rừng Cổ Thụ*), **sinh sản** (*Mỏ Đá Sâu*), và **ấp nở rời Deck** (*Trứng Hỏa Long/Băng/Thuế*).
3. **Items thuần Kinh tế Vòng quay — Ngọc Thuộc tính & Merge thuần Chiến đấu:**
   - **Items** *chỉ tác động lên Máy quay `4×5`* (sắp xếp lưới Pass 0, cộng nền Pass 1, nhân hệ số góc/cuối kỳ Pass 4, hoặc mở rộng Spin Cap).
   - **Ngọc Thuộc tính (Element Gems) & Merge (`★1 → ★2 → ★3`)** tác động trực tiếp lên chiến trường Thủ thành.
4. **3 Quốc gia, 1 Engine Thống nhất:** Toàn bộ tài nguyên, biểu tượng và trụ đều dựa trên mô hình trừu tượng 3 Tài nguyên (`Mat-A`, `Mat-B`, `Mat-C`) + `Vàng`, giúp việc mở rộng từ 1 Quốc gia (MVP) lên 3 Quốc gia (Full Game) cực kỳ sạch sẽ.

---

## 2. Hệ Thống 3 Quốc Gia (Factions) & Mô Hình Tài Nguyên

Người chơi chọn **1 trong 3 Quốc gia** ở đầu mỗi Run. Cả 3 dùng chung hệ thống **3 Tài nguyên Xây dựng (`Mat-A`, `Mat-B`, `Mat-C`) + Vàng (`Gold`)**, nhưng sở hữu bộ đồ họa Pixel Art, danh sách Trụ/Hero/Symbol đặc trưng và **Nội tại Quốc gia** riêng biệt:

| Thuộc tính | Quốc gia 1 (MVP Full): **Vương Quốc Aethel** *(Fantasy)* | Quốc gia 2 (Blueprint): **Liên Minh Bánh Răng** *(Steampunk)* | Quốc gia 3 (Blueprint): **Đô Thị Tân Kỷ Nguyên** *(Sci-Fi)* |
| :--- | :--- | :--- | :--- |
| **Phong cách Pixel** | Lâu đài đá, rừng xanh, phép thuật cổ điển | Pháo đài đồng thau, ống khói hơi nước, bánh răng | Đại đô thị neon, tháp kính, tường năng lượng |
| **Mat-A** *(Xây nhanh)* | **Gỗ** (`Wood`) | **Than** (`Coal`) | **Quặng** (`Ore`) |
| **Mat-B** *(Xây nặng)* | **Đá / Quặng** (`Stone`) | **Thép** (`Steel`) | **Vi mạch** (`Alloy`) |
| **Mat-C** *(Phép / Cao cấp)* | **Tinh thể Mana** (`Mana`) | **Tinh thể Điện** (`Volt`) | **Lõi Năng lượng** (`Core`) |
| **Đơn vị Tiền tệ** | **Vàng** (`Gold`) | **Vàng / Bạc** (`Gold`) | **Vàng / Credits** (`Gold`) |
| **Nội tại Quốc gia** | **Ân sủng Hoàng gia:** Mỗi lần Merge Trụ hoặc Hero lên `★2`/`★3` hoàn thưởng ngay `+8 / +20 Vàng`. | **Quá áp Lò hơi:** Bấm Spin ngay giữa lúc đang thủ thành giúp toàn bộ Trụ tăng `+20%` tốc đánh trong 4 giây. | **Thuật toán Giao dịch:** Được `1 lần Reroll miễn phí` ở mọi màn Draft & Shop sau kỳ Tax. |
| **Trụ Cơ bản (4 loại)** | Cung thủ · Pháo đá · Tháp Phép · Doanh trại | Súng trường · Pháo cối · Cột Điện · Chốt Cơ khí | Súng Laser · Pháo Plasma · Tháp EMP · Trạm Drone |
| **Thế lực Xâm chiếm** | Goblin, Orc, Kỵ sĩ Phản loạn, Rồng Công thành | Không tặc Hơi nước, Golem Đồng, Xe Khoan | Bầy Alien/Vek, Quân nổi loạn Cyber, Mech Địch |

---

## 3. Vòng Lặp Cốt Lõi (Core Loop) & Nhịp Chơi

### Sơ đồ Luồng Chơi Tổng Quan (Core Loop)

**Chuỗi chính (3 Map × 20–30 Màn · 1 Wave = 1 Màn):**  
`1. Chọn Quốc Gia` ➜ `2. Pha Chuẩn Bị (Quay 4×5 + Xây/Sửa Tường & Trụ)` ➜ `3. Pha Horde Siege (1 Wave = 1 Màn, có Cooldown màn ⇄ Mở 4×5 Slow-mo 0.25×)` ➜ `4. Màn Chuyển 1: Đóng Thuế định kỳ (mỗi 5 màn) & Draft Item` ➜ `5. Màn Chuyển 2: Shop Thành Phố` ➜ *(Hết Map 1 giữ nguyên Items & Symbols sang Map 2 → Map 3!)*

| Bước | Trạng thái | Hành động chính của Thành Chủ | Điều kiện chuyển tiếp / Rẽ nhánh |
| :---: | :--- | :--- | :--- |
| **1** | **Khởi đầu Run** | Chọn 1 trong 3 Quốc gia; nhận Vàng khởi đầu (`40 Gold`), Hero `★1` và **Deck 4×5 khởi đầu (`7 ô Common`)**. | ➜ Vào **Map 1 — Màn 1** (20–30 màn/Map; chuẩn **25 màn**). |
| **2** | **Pha Chuẩn Bị Màn** | Quay máy `4×5` (`1G/lượt`), chọn **1/3 Symbol sau mỗi Spin**, **Sửa HP Tường/Trụ bị hư**, Xây/Nâng cấp Trụ, đặt Hero & Merge `★1→★3`. | Bấm **Gọi Wave (1 Màn)** ➜ Sang **Pha Horde Siege**. |
| **3** | **Pha Horde Siege (Real-Time)** | Bầy quái **Flood số lượng lớn** tràn từ đa hướng tấn công Tường Thành & Trụ (theo đồng hồ/cooldown màn). | **Mở 4×5 bất cứ lúc nào** (Slow-mo `0.25×` hoặc Pause). **City HP = 0** ➜ Game Over. **Dọn hết Wave màn lẻ** ➜ nhận thưởng & sang Màn kế; **Mỗi `5` màn** ➜ vào **Kỳ Thuế**. |
| **4** | **Màn chuyển 1: Đóng Thuế & Draft Item** | Nộp **Tax định kỳ** (+ Nợ cũ `×1.2` nếu có). Nếu thiếu tiền: **Bán tháo Trụ/Hero/Bench giá 50%** hoặc **Ghi Nợ (+20% lãi)**. | **Trễ Nợ 3 kỳ liên tiếp** ➜ Game Over. **Qua kỳ Tax** ➜ Thưởng **`+1 🎲 +1 ✂️ Token`** + mở **Draft chọn `1/3 Item mới`** ➜ Sang **Shop**. |
| **5** | **Màn chuyển 2: Shop & Chuyển Map** | Mua **Token, Hero, Ngọc, Vật Liệu Đặc Biệt, Item** hoặc Reroll Shop. | **Hết Màn 25/50 (Hạ Map Boss)** ➜ **Giữ nguyên 100% Items & Symbols trong Deck**, sang Map kế! **Hạ Boss cuối Map 3** ➜ **Victory!** |

### 3.1. Chi tiết từng Giai đoạn trong 1 Kỳ Thuế (1 Stage = 1 Tax Cycle)
1. **Đầu Game (Khởi tạo Run):**
   - Thành Chủ bắt đầu với **City HP = `20`** (quái thường lọt cổng trừ `1 HP`, Xe Phá Thành trừ `3 HP`, Boss trừ `5 HP`), **Vàng khởi đầu = `40 Gold`**, `1 Hero cơ bản ★1` đứng chặn trước cổng, `1 🎲 Reroll Token`, `1 ✂️ Removal Token`, và **Deck 4×5 khởi đầu (`7 Symbols`)**.
2. **Pha Chuẩn bị & Pha Thủ Thành Real-Time (Song hành Live Spin):**
   - Trước khi bấm **Start Wave**, người chơi có thể quay Máy `4×5` ngay, chọn **1 Symbol từ Post-Spin Draft** nạp vào Deck (hoặc dùng `🎲 Đổi` / `⏭ Bỏ qua`), xây Trụ Cơ bản bằng `Mat-A/B/C`, kéo Trụ Nâng Cao/Hero từ **Bench (8 ô)** ra bản đồ, **Merge**, gắn **Ngọc Thuộc tính**, hoặc xóa Symbol yếu bất kỳ lúc nào ở tab `📖 DECK` bằng `✂️ Removal Token`.
   - Khi bấm **Start Wave**, quái tràn ra theo tuyến đường mòn (**Fixed-Path TD**) tiến về Cổng Thành. Diệt quái rơi trực tiếp **Vàng** bay về quỹ!
   - **Live `4×5` Overlay:** Bất cứ lúc nào trong lúc quái đang chạy, người chơi có thể bấm mở **Máy Quay `4×5`** — bản đồ thủ thành lập tức chuyển sang **Slow-mo `0.25×`** (kèm nút **Pause `0×`** tùy chọn) để vừa theo dõi nhịp trận chiến, vừa tiêu số Vàng vừa nhặt được để quay gấp Trứng Trụ, Hero hoặc Tài nguyên cứu nguy!
   - **Điều kiện hoàn tất Màn:** Tiêu diệt toàn bộ quái của màn **VÀ** hoàn thành đủ **Spin Quota** (`5/5/6/6/7/7 lượt`). Nếu hết quái mà vẫn quay thiếu lượt, hệ thống nhắc quay nốt (hoặc cho phép bấm **Đóng Tax ngay** nếu người chơi đã đủ `Tax + Nợ` và không muốn quay thêm).
3. **2 Màn Chuyển Tiếp sau mỗi Màn (Transition 1 → Transition 2):**
   - **Màn chuyển 1 — Đóng Thuế (Tax) & Draft Item:**
     - Hệ thống yêu cầu nộp **Tax** (+ toàn bộ **Nợ cũ × 1.2** nếu kỳ trước nợ).
     - Nếu đủ Vàng → trừ tiền, reset cảnh báo Nợ về `0/3`, **tặng ngay `+1 🎲 Reroll Token` + `+1 ✂️ Removal Token`**, và mở **Draft ngẫu nhiên: chọn 1 Item trong 3 lựa chọn**!
     - Nếu thiếu Vàng → người chơi có 2 lựa chọn (hoặc kết hợp):
       1. **Bán tháo Trụ / Hero / Thẻ Bench** với **giá rẻ (`50%` giá trị quy đổi)** để gom đủ tiền trả ngay.
       2. **Ghi Nợ (Defer Debt):** Số tiền còn thiếu sẽ nhân **`1.2×` (lãi 20%)** cộng vào Tax kỳ sau, đồng thời tăng bộ đếm **Cảnh báo Nợ (`1/3 → 2/3 → 3/3 = Game Over`)**. *(Khi ghi nợ ở Strike 1–2 vẫn được nhận Draft Item để có cơ hội gượng dậy ở kỳ sau!)*
   - **Màn chuyển 2 — Shop Thành Phố (City Market):**
     - Mở gian hàng gồm: **Nút mua thêm `🎲 Reroll Token` (`6G`) & `✂️ Removal Token` (`8G`)**, **2 Thẻ Hero để chiêu mộ**, **2 Ngọc Thuộc tính**, **2 Items tăng cường vòng quay `4×5`**, và nút **Reroll Shop** (tốn `5 Gold`, tăng `+3 Gold` mỗi lần reroll trong cùng phiên Shop). *(Sau Kỳ 6 thắng Rồng Công Thành & đóng Thuế cuối cùng sẽ chuyển thẳng Victory.)*

---

## 4. Cơ Chế Máy Quay 4×5 (Slot Economy, 4-Pass Resolution, Symbols & Items)

> **Tài liệu thiết kế đầy đủ (kèm sơ đồ Pass 0→4, 3 ví dụ tính toán tay & đề xuất 10 Items / 5 Symbols / 4 Essences từ *Luck be a Landlord*):** xem [Concept_B_Slot_Symbols_And_Items_Design.md](file:///d:/workspace/PERSONAL/antigraivity/landlord/docs/Concept_B_Slot_Symbols_And_Items_Design.md).

### 4.1. Luật Vận Hành Lưới 4×5 (Unlimited Deckbuilder Chuẩn *Luck be a Landlord*)
- Mỗi lượt **Spin** chỉ tốn **`1 Gold`** (`0 Gold` chống kẹt mềm khi hết Vàng hoặc sở hữu *Bánh Răng Mạ Vàng*).
- **Không giới hạn số lá Deck (`> 20` ô thì Random):** Các Spawner (*Mỏ Đá Sâu, Lều Kiểm Lâm, Vua Midas, Xưởng Chế Tác*) **luôn thêm Symbol mới vào Deck bất kể Deck đã vượt 20 ô**. Mỗi lượt Spin, hệ thống bốc ngẫu nhiên tối đa `20` lá từ Deck lên lưới `4×5` (trừ tối đa 2 ô Khóa từ *Xúc Xắc Bạc*).
- **Trọng số 5 Phẩm Cấp (`C / U / R / VR / L`) chia theo 3 Map (60–90 Màn):** Map 1 Đầu (`68/25/6/1/0%`) → Map 1 Cuối (`52/30/14/3.5/0.5%`) → Map 2 (`36/32/22/8/2%`) → Map 3 (`22/28/28/16/6%`).
- **Post-Spin Draft & Sắc Lệnh:** Sau mỗi lượt quay chọn `1/3` Symbol (`⏭ Bỏ qua` hoặc `🎲 Reroll`), tỉa Deck mọi lúc ở tab `📖 DECK` bằng `✂️ Removal Token`.
- **Quy trình tính toán 5 pha (`Pass 0 → Pass 4`)** chi tiết xem tại [Concept_B_Slot_Symbols_And_Items_Design.md](file:///d:/workspace/PERSONAL/antigraivity/landlord/docs/Concept_B_Slot_Symbols_And_Items_Design.md).

### 4.2. Bộ Starter Deck 7 Ô & Kho 46 Symbols / 35 Items / 6 Essences (Tóm Tắt `v3.0`)
- **Starter Deck 7 ô mới (`100% Common`):** `2× Khu Rừng (C)` · `1× Mầm Cây (C)` · `1× Quặng Đá (C)` · `1× Đồng Xu Vàng (C)` · `1× Tiều Phu (C)` · `1× Thợ Đào Mỏ (C)`. *(Các Symbol nòng cốt như `Thợ Rèn`, `Rừng Cổ Thụ`, `Thái Dương Thạch` đã được đẩy lên `VR` để cân bằng đường dài 3 Map; `Mỏ Đá Sâu` & `Lều Kiểm Lâm` (`R`) chuyển sang đẻ theo tỷ lệ random!)*
- **Bảng đầy đủ 46 Symbols (`11C · 12U · 12R · 7VR · 4L`), 35 Items (`8C · 9U · 10R · 5VR · 3L`) và 6 Tinh Chất (`Essences`)** được định nghĩa chi tiết kèm số liệu tại Mục 4–6 của [Concept_B_Slot_Symbols_And_Items_Design.md](file:///d:/workspace/PERSONAL/antigraivity/landlord/docs/Concept_B_Slot_Symbols_And_Items_Design.md).

> **Quy tắc bất biến:** **Items** vẫn chỉ xoay quanh kinh tế vòng quay `4×5`, giữ nguyên qua cả 3 Map; một số Item/Symbol chiến thuật cao hỗ trợ sửa HP Tường/Trụ, bắn pháo dọn Flood hoặc buff tốc đánh khi mở máy quay giữa trận!

---

## 5. Hệ Thống Thủ Thành (Horde Flood Siege), Tường/Trụ Tiêu Hao & Ngọc Thuộc Tính

### 5.1. Chiến Trường Quái Flood & Tường Thành Tiêu Hao
- Mỗi màn (**1 Wave = 1 Màn**) quái **không đi theo 1 tuyến đường cố định** mà tràn theo dạng **Flood / Horde số lượng lớn** từ nhiều hướng rìa bản đồ, có **đồng hồ / cooldown màn**.
- **Tường Thành & Trụ là Đơn Vị Tiêu Hao:** Mỗi phân đoạn Tường (`3/4/5` đoạn theo Map) & Trụ đều có thanh **HP**, **Giáp (`Armor`)**, **Kháng Phép (`MagicRes`)**, **ATK / ASPD / Tầm bắn**, và **Hệ nguyên tố khắc chế**. Khi hư hại (`HP > 0`), kích hoạt **Sửa chữa theo thời gian (`3 Vàng + 3 Gỗ/Đá` hồi dần `30% Max HP` trong `5s`)** — vẫn nhận sát thương bình thường trong lúc sửa. Khi **Tường vỡ (`0 HP · BREACH`)**, **KHÓA sửa chữa khi còn quái trong lỗ hổng**; phải đẩy lùi/dọn sạch quái ra ngoài mới được xây/sửa lại đoạn Tường đó!
- **Hero 100% Tự Động (`2` Trạng thái — `Trên Tường` vs. `Thành Vỡ Cận Chiến`):** Toàn bộ Hero tự động hành động (không điều khiển tay). Khi **Trên Tường**, Hero `Ranged` bắn cả quái đất lẫn bay; Hero **`Melee` chỉ phát Passive Aura + Skill hỗ trợ và đánh Quái Bay** (không đánh xuống đất). Khi **Tường vỡ (`BREACH`)**, Hero **tự nhảy xuống cận chiến** tại lỗ hổng — lúc này **Hero `Melee` có lợi thế vượt trội** (`HP/Giáp` cao, `Block 2–4` quái, chém lan & đẩy lùi cực mạnh) để mở đường sửa Tường! Chi tiết xem tại [Concept_B_Combat_Walls_Heroes_And_Counters_Design.md](file:///d:/workspace/PERSONAL/antigraivity/landlord/docs/Concept_B_Combat_Walls_Heroes_And_Counters_Design.md).

### 5.2. Trụ Cơ Bản vs. Trụ Nâng Cao (Quốc Gia 1 — *Vương Quốc Aethel*)

#### 4 Trụ Cơ Bản (Xây & nâng cấp bằng **Vàng + Gỗ/Đá/Mana + Vật Liệu Đặc Biệt ở `★3`**)
| Tên Trụ | Chi phí xây (`★1`) | Chi phí nâng cấp (`★2` / `★3`) | Vai trò chiến thuật |
| :--- | :--- | :--- | :--- |
| **1. Tháp Cung Thủ** *(Archer)* | `4 Gỗ + 6G` | `★2: 6 Gỗ + 2 Đá + 12G` · `★3: 10 Gỗ + 4 Đá + 24G + 1 Tinh Thể Sét` | Sát thương đơn ổn định, bắn được quái Bay (`Flying`). |
| **2. Pháo Đá** *(Catapult)* | `3 Gỗ + 4 Đá + 8G` | `★2: 4 Gỗ + 6 Đá + 14G` · `★3: 6 Gỗ + 10 Đá + 26G + 1 Hỏa Tinh` | Sát thương lan **AoE**, khắc chế bầy quái đông & phá giáp. |
| **3. Tháp Phép** *(Mage)* | `2 Đá + 4 Mana + 8G` | `★2: 3 Đá + 6 Mana + 14G` · `★3: 5 Đá + 10 Mana + 26G + 1 Lõi Băng` | **Xuyên giáp vật lý**, khắc chế quái Giáp nặng (Orc/Golem). |
| **4. Doanh Trại Lính** *(Barracks)* | `3 Gỗ + 3 Đá + 8G` | `★2: 5 Gỗ + 5 Đá + 14G` · `★3: 8 Gỗ + 8 Đá + 26G + 1 Thép Thánh` | Sinh lính đứng chặn quái trên đường để Trụ khác xả đạn! |

#### 5 Trụ Nâng Cao *(2 Đường sở hữu & nâng sao: Quay/Merge miễn phí **HOẶC** Chế tạo từ Vàng + Vật Liệu Đặc Biệt)*
| Tên Trụ Nâng Cao | Vật Liệu Đặc Biệt tương ứng | Cơ chế đặc trưng |
| :--- | :---: | :--- |
| **1. Hỏa Long Tháp** *(Dragon Spire)* | *Hỏa Tinh* (`R`) | Phun cầu lửa AoE thiêu đốt theo thời gian (DoT), cực mạnh khi lên `★2`/`★3`. |
| **2. Băng Phong Đài** *(Frost Obelisk)* | *Lõi Băng Vĩnh Cửu* (`R`) | Bắn vòng băng làm chậm toàn bộ quái trong bán kính và có xác suất đóng băng `1.2s`. |
| **3. Lôi Đài Thiên Phạt** *(Storm Pylon)* | *Tinh Thể Sấm Sét* (`VR`) | Phóng sét nảy qua `4 mục tiêu`, sát thương tăng dần theo từng cú nảy. |
| **4. Tháp Thu Thuế** *(Tax Bastion)* | *Ấn Chú Hoàng Gia* (`L`) | Bắn đạn vàng tốc độ cao; **mọi quái chết trong tầm tháp rơi thêm `+50% Vàng`**! |
| **5. Đài Triệu Hồi Vệ Binh** *(Paladin Keep)* | *Thép Thánh Quang* (`VR`) | Triệu hồi Hiệp sĩ giáp nặng có khiên phản sát thương & hồi máu cho Hero đứng gần. |

### 5.3. Đội hình 6 Auto-Heroes Đóng Đồn Trên Tường (`100% Tự Động — 2 Trạng Thái`)
- **Trên Tường (`WALL INTACT`):** Hero **`[Ranged]`** (*Lyra, Sol, Bram VR, Seraphina L*) bắn cả quái đất lẫn Bay + phát Aura; Hero **`[Melee]`** (*Vanguard, Gilded Rogue*) không đánh xuống đất mà phát **Passive Aura**, Skill hỗ trợ và chém **Quái Bay**.
- **Thành Vỡ (`BREACH COMBAT`):** Hero nhảy xuống lỗ hổng — **`[Melee]`** phát huy lợi thế tối đa (HP/Giáp dày, `Block 2–4`, chém lan & đẩy lùi bầy Flood để mở khóa sửa Tường); **`[Ranged]`** lùi sau bắn cầm cự (`Block 0`). Hero chỉ ngất (`12s` · `9s` ở `★3`) khi tự tụt về `0 HP` rồi tự hồi sinh.
- *(Bảng chỉ số chi tiết 6 Auto-Heroes xem tại `docs/Concept_B_Combat_Walls_Heroes_And_Counters_Design.md`.)*

### 5.4. Luật Nâng Cấp, Vật Liệu Đặc Biệt (`SpecMat`), Merge & 5 Ngọc Thuộc Tính
- **Kinh tế & Phân tầng 5 Phẩm cấp (`Common / Uncommon / Rare / Very Rare / Legend`):** Vàng đến từ **Vòng quay `4×5` + Giết quái**; Gỗ/Đá/Mana đến từ **Vòng quay `4×5`**; **5 Vật Liệu Đặc Biệt** đến từ **Vòng quay (Lò Tinh Luyện / Rương Hoàng Gia / Lò Rèn Cổ Đại), xuất hiện ngẫu nhiên ở Shop Thành Phố, và rơi chắc chắn khi Giết Boss**.
- **Trụ Cơ Bản:** Xây mới (`★1`) và nâng cấp (`★1 → ★2 → ★3`) bằng **Vàng + Gỗ/Đá/Mana**, riêng đột phá `★3` cần thêm `1` Vật Liệu Đặc Biệt tương ứng.
- **Trụ Nâng Cao & Hero:** Có thể **kéo Merge 2 bản sao giống nhau cùng cấp** (`★1+★1→★2` tăng `×1.75`; `★2+★2→★3` tăng `×2.80`) HOẶC dùng **Vàng + Vật liệu + Vật Liệu Đặc Biệt** để chế tạo/nâng sao trực tiếp nếu thiếu bản sao!
- **5 Ngọc Thuộc tính (`FIRE`, `ICE`, `LIGHTNING`, `POISON`, `LIGHT`) & 6 Phản ứng Nguyên tố:** Khi Trụ/Hero `★2+` khảm **2 viên Ngọc khác loại**, đòn đánh kích hoạt **Phản ứng Nguyên tố** (vd: *Lửa + Băng = Sốc Nhiệt `×1.5 DMG`*, *Băng + Sét = Siêu Dẫn trừ `40% Armor` AoE*, *Lửa + Độc = Khí Nổ AoE*). *(Chi tiết đầy đủ công thức xem trong `Concept_B_Balance_And_Assets_Spec.md`.)*

---

## 6. Quái Vật Xâm Chiếm & Boss Công Thành

| Loại Quái | Xuất hiện | HP / Tốc độ / Giáp | Vàng rơi | Đặc điểm & Cách khắc chế |
| :--- | :---: | :--- | :---: | :--- |
| **1. Goblin Đạo Chích** | Kỳ 1+ | Thấp · Nhanh · 0% | `+2 Gold` | Đi theo bầy đông; khắc chế bằng Pháo Đá / Lửa. |
| **2. Bộ Binh Phản Loạn** | Kỳ 1+ | Vừa · Vừa · 20% | `+3 Gold` | Đơn vị chuẩn, dễ bị Hero chặn lại. |
| **3. Dơi / Kỵ Sĩ Bay** *(Flying)* | Kỳ 2+ | Thấp · Nhanh · 0% | `+4 Gold` | **Bay qua Hero & Doanh trại**; bắt buộc có Trụ Cung, Phép hoặc Cung Thần! |
| **4. Chiến Binh Giáp Sắt** | Kỳ 2+ | Cao · Chậm · 60% | `+6 Gold` | Kháng sát thương vật lý mạnh; khắc chế bằng **Tháp Phép / Ngọc Độc**. |
| **5. Pháp Sư Hắc Ám** | Kỳ 3+ | Vừa · Vừa · Kháng Phép | `+7 Gold` | Hồi máu cho quái xung quanh; cần Cung / Sát thủ kết liễu sớm. |
| **6. Xe Phá Thành** *(Ram)* | Kỳ 4+ | Rất cao · Chậm · 40% | `+12 Gold` | Trừ `3 City HP` nếu lọt cổng; khắc chế bằng **Ngọc Băng + Ngọc Độc**. |
| **BOSS 1 (Kỳ 3): Tướng Quân Orc** | Kỳ 3 | Rất cao · Gầm tăng tốc đồng minh | `+40 Gold` + `1 Ngọc` + `1–2 Vật Liệu Đặc Biệt` | Mỗi 10s hất tung Hero đang chặn nó. |
| **BOSS 2 (Kỳ 6): Rồng Công Thành** | Kỳ 6 | Cực cao · Phun lửa đóng băng 1 Trụ trong 4s | **Chiến thắng Run!** *(+ Ấn Chú Hoàng Gia nếu đánh Endless)* | Kiểm tra toàn diện đội hình `★3`, Ngọc Thuộc tính và nền kinh tế 4×5! |

---

## 7. Kinh Tế Vàng, Đường Cong Thuế (Tax), Nợ 3 Kỳ & Bán Tháo

### 7.1. Bảng Cân Bằng 6 Kỳ Thuế (1 Full Run ~18–25 phút — Nhịp Spin Cap `5-5-6-6-7-7` chuẩn *LbaL*)

| Kỳ (Stage) | Số lượt Spin bắt buộc | Giá 1 Spin | Tổng chi phí Spin | Vàng rơi dự kiến từ Wave | Thuế **Tax** phải nộp | Ghi chú tiến trình |
| :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **Kỳ 1** | `5` | `1 Gold` *(0G nếu hết Vàng)* | `5 Gold` | `~35 Gold` | **25 Gold** | Mở Deck 7 ô + Post-Spin Draft xây nền tảng. |
| **Kỳ 2** | `5` | `1 Gold` | `5 Gold` | `~55 Gold` | **45 Gold** | Xuất hiện Dơi Bay & Giáp Sắt; kích hoạt các cặp Ngọc đầu tiên. |
| **Kỳ 3 (Mini-Boss)** | `6` | `1 Gold` | `6 Gold` | `~95 Gold` | **75 Gold** | **BOSS 1: Tướng Quân Orc** + Pháp Sư Hắc Ám. |
| **Kỳ 4** | `6` | `1 Gold` | `6 Gold` | `~115 Gold` | **115 Gold** | Xuất hiện Xe Phá Thành (`3 City HP`). |
| **Kỳ 5** | `7` | `1 Gold` | `7 Gold` | `~145 Gold` | **165 Gold** | Bão Thép & Hắc Ám, hoàn thiện combo Thuế/Kho Bạc + `★2/★3`. |
| **Kỳ 6 (Final Boss)** | `7` | `1 Gold` | `7 Gold` | `~190 Gold` | **230 Gold** | **FINAL BOSS: Rồng Công Thành** — Đóng Thuế cuối là **Victory**! |

### 7.2. Công thức Nợ 3 Kỳ & Bán Tháo Giá Rẻ
- **Bán tháo khẩn cấp (Fire Sale):** Tại màn Đóng Tax (hoặc bất cứ lúc nào trong Pha Chuẩn bị), Thành Chủ có thể bán bất kỳ Trụ hoặc Hero nào để thu ngay **`50%` giá trị quy đổi ra Vàng** (vd: Trụ `★1` = `10 Gold`, `★2` = `25 Gold`, `★3` = `60 Gold`; Hero `★1` = `15 Gold`, `★2` = `35 Gold`, `★3` = `80 Gold`).
- **Ghi Nợ (Debt Carry-Over):**
  - Nếu sau khi nộp hết Vàng hiện có vẫn thiếu `Shortfall > 0`:
    - `NextDebt = ceil(Shortfall × 1.2)` (cộng thẳng vào kỳ Tax tiếp theo với **lãi 20%**).
    - `DebtStrikes += 1` (hiển thị nổi bật: `Nợ: 1/3`, `2/3` đỏ nhấp nháy!).
    - Nếu `DebtStrikes >= 3` → **Thua cuộc ngay lập tức (Bị Hội đồng Truất ngôi)**.
    - Nếu ở kỳ tiếp theo bạn nộp đủ `Tax_kỳ_mới + NextDebt` → **`NextDebt = 0` và `DebtStrikes` reset về `0/3`**!

---

## 8. Thiết Kế UI/UX Pixel Art & Màn Hình Chơi (Chốt Chuẩn UX/UI v6 — Tỉ lệ 35% / 65%)

> **Prototype tương tác:** [city_lord_ui_v6.html](file:///d:/workspace/PERSONAL/antigraivity/landlord/mockups/city_lord_ui_v6.html) (`http://127.0.0.1:8765/mockups/city_lord_ui_v6.html`).

| Khu vực màn hình | Tỉ lệ & Vị trí | Thành phần hiển thị & Tương tác chính |
| :--- | :---: | :--- |
| **Thanh Thông Số (Top HUD)** | Trên cùng (`100%` rộng, siêu gọn) | Huy hiệu Quốc gia & Tiến trình (`AETHEL · MAP 1 · M12/25`), **Vàng** (`64G`), 3 Tài nguyên (`Gỗ / Đá / Mana` bằng Pixel Sprite `16×16`), **Khoáng Tinh Đặc Biệt (`SpecMat`)**, **City HP** (`18/20`), **Spin** (`3/5`), **Tax định kỳ** (`75G`), & **Cảnh báo Nợ** (`0/3`). |
| **Khối Tab Điều Hành + Máy Quay 4×5** | **Bên Trái (`35%` rộng khi mở · thu gọn còn `~5%` bằng nút `<<<` / `>>>`)** | Thanh Tab dọc gắn mép phải khối trái gồm **4 Tab ngang hàng**: **`🎰 4×5`** (lưới 20 ô chọn ngẫu nhiên khi `Deck > 20`, viền 5 Phẩm cấp `C/U/R/VR/L`, **Cần Gạt `-1G`**, **Inspector Card** khi click Ô/Item soi `Pass 0→4`, khay **8 Items** giữ nguyên qua 3 Map), **`📜 THUẾ`** (Đóng Tax mỗi 5 màn, Bán tháo 50%, Ghi Nợ +20%, Draft Item), **`💰 SHOP`** (Token, Hero, Ngọc, SpecMat, Items), **`📖 DECK`** (`∞` lá + xóa bằng `✂️ Removal Token`). |
| **Chiến Trường Horde Flood Siege (3 Lớp)** | **Bên Phải (`65%` rộng · bung lên `~95%` khi bấm `<<<`) — LUÔN HIỂN THỊ** | Nền bản đồ **Horde Map 1 `420×220`** (*Agent Sprite Forge*): bên trái quái Flood tràn đa hướng; **Lớp 1** Rào Chông, Hào Dầu Lửa, Bẫy, Doanh Trại Tiền Tiêu; **Lớp 2** `3/4/5` **Phân đoạn Tường tương tác** (click từng đoạn để sửa `Repair-Over-Time`, nâng cấp, hoặc xem trạng thái `BREACH!` + `Breach Repair Lock`) kèm chốt **Auto-Hero 2 trạng thái**; **Lớp 3** Trụ Nội Thành + Cổng Thành. Khi đang mở `🎰 4×5` giữa Wave tự **Slow-mo `0.25×`**. |
| **Khay Đáy Đa Tab (Bottom Dock)** | Dưới chân Chiến trường (`65%` / `95%`) | **6 Tab chiến thuật gọn:** **`📦 Bench (MERGE!)`**, **`🏗️ Xây Trụ`**, **`🛡️ Công Sự (5)`**, **`🧱 Tường & Sửa`**, **`💎 Ngọc & Khắc Hệ`**, **`⚔️ 6 Auto-Heroes`**, kèm nút **`▶ MÀN KẾ`** ở góc phải. |

- **Điểm mạnh UX v6:** Mọi thao tác Deckbuilder (`35%` trái) và kiểm soát Tường/Công sự/Trụ (`65%` phải) chạy song song không che khuất nhau; bấm **`<<<`** để thu gọn khung trái là bung chiến trường lên `~95%`.
- **Chuột phải soi thông tin (Hold Right-Click Tooltip · `v2.9`):** **Nhấn giữ chuột phải** lên bất kỳ ô `4×5`, Draft Card, Item, Shop Offer, Deck, Bench, Trụ, Công sự, Ngọc, Hero hoặc Công trình/Tường trên bản đồ ➜ bật Tooltip chi tiết ngay với **viền & nền màu theo độ hiếm** (Common Xám, Uncommon Xanh Lá, Rare Xanh Dương, Very Rare Tím, Legend Cam — **không ghi ký tự `[C]/[U]/[R]/[VR]/[L]` sau tên**), hiển thị tài nguyên bằng **icon pixel**, và **tự biến mất khi thả chuột phải**.
- **Xóa Tab `4 Walls & Repair` (`v2.9`):** Bottom Dock rút gọn còn **5 Tab** (`Bench / Build Towers / Forts / Gems / Heroes`). Click trực tiếp vào **Tường Thành** hoặc **Trụ/Công sự** trên bản đồ để hiện thanh tác vụ ngữ cảnh (**`Repair: 5.0s`**, **`Rebuild: 6.5s`** qua Đội Builder khi Tường vỡ & đã dọn sạch quái, **`Upgrade`**, **`Fire Sale 50%`**).
- **Quy hoạch Bàn cờ `16 L1 + 16 L3` & Quái/Vàng `×2` (`v2.9`):**
  - **16 ô `L1` sát chân tường (`4` ô mỗi mặt NW/NE/SW/SE):** Xây Bẫy (`Barricade`, `Oil Trench`, `Frost Trap`) và **Tường Đá Ngoại Vi (`Outer Stone Wall`)**.
  - **16 ô `L3` nội thành (`4×4`):** Xây toàn bộ Trụ chiến đấu + Công trình Quân sự/Công binh gồm **Vanguard Barracks**, **Archery Range** *(Nhà Cung xuất 2–3 Cung Thủ bắn Ground & Flying `1.80` ô)*, **Paladin Keep**, và **Builder Guild** *(Nhà Builder tuyển `+1` Royal Builder & tăng `+20%/+35%/+50%` tốc độ xây/sửa)*.
  - **Horde Flood `×2`:** Số lượng quái mỗi màn tăng `2×` kèm lượng Vàng rơi `2×`; đi kèm công cụ mô phỏng Monte-Carlo `godot/tests/economy_balance_sim.gd` kiểm định xác suất & đường cong Thuế.
- **Slow-Mo `0.25×` Tự Tắt & Chủ Động Bật/Tắt (`v2.8`):** Khi đang mở Tab `🎰 4×5` giữa Wave, Slow-Mo `0.25×` tự kích hoạt **chỉ khi còn lượt quay Gamble/Draft**; ngay khi quay xong hết Quota hoặc bước vào màn Thuế (`TAX`), tốc độ chiến trường tự trả về `1×` (vô hiệu hóa `0.25×`). Người chơi vẫn có thể **bấm trực tiếp vào huy hiệu `SLOW-MO 0.25x [ON/OFF]`** ở góc trên trái bản đồ để bật/tắt thủ công giữa Wave.

### 8.1. Chu kỳ Ngày / Đêm (`DAY / NIGHT`) & Giới Hạn Tầm Bắn Trụ (`0.50 – 2.00` Ô `12×12`)
- **Chu kỳ Ngày / Đêm xen kẽ theo Màn (`get_time_of_day_for_stage`):**
  - **Màn lẻ (`1, 3, 5, ...`):** **`DAY` (Ban Ngày)** — Ánh nắng sáng rõ; `+10%` tốc độ Builder, `+10%` sát thương `PHYS` & `LIGHT`.
  - **Màn chẵn (`2, 4, 6, ...`) & Boss Màn `25`:** **`NIGHT` (Ban Đêm)** — Trời tối sao đêm, thắp quầng lửa sáng quanh Thành, Tường, Trụ & Hào Dầu; `-15%` tầm bắn cho các Trụ **không thuộc hệ Lửa/Ánh Sáng** (tối thiểu `0.50` ô), đổi lại `+20%` Vàng rơi, `+20%` sát thương `FIRE` / `POISON` / `LIGHT`, `+10%` tốc chạy Quái, `-10%` tốc độ Builder. (Bấm nút `DAY / NIGHT` góc trên phải bản đồ để xem trước cả hai chế độ).
- **Chuẩn Tầm Bắn Trụ trên Bàn Cờ Isometric `12×12` (`0.50` – `2.00` ô, kèm vòng tầm bắn trực quan khi chọn/hover):**
  - **Trại Tiền Tiêu (`Melee`):** `Vanguard Barracks`: **`1.15` ô** *(vòng phòng thủ quanh vị trí nhà, đủ tầm lao ra đánh quái bám Tường)* · `Paladin Keep`: **`1.20` ô**.
  - **Trụ Khống Chế / Phép Tầm Ngắn–Trung:** `Frost Obelisk`: **`1.25` ô** · `Arcane Spire`: **`1.50` ô** *(Giữ nguyên tầm ban đêm)* · `Dragon Spire`: **`1.60` ô** *(Giữ nguyên tầm ban đêm)*.
  - **Trụ Tầm Trung–Xa:** `Tax Bastion`: **`1.75` ô** *(Giữ nguyên tầm ban đêm)* · `Storm Pylon`: **`1.85` ô** *(Chain tối đa `1.15` ô)*.
  - **Trụ Bắn Xa Tối Đa:** `Archer Tower`: **`2.00` ô** (`1.70` ô vào Ban Đêm nếu chưa gắn Ngọc Lửa/Sáng) · `Catapult`: **`2.00` ô** (`1.70` ô vào Ban Đêm nếu chưa gắn Ngọc Lửa/Sáng).

### 8.2. Nâng Cấp Đồ Họa 2.5D, Huy Hiệu Thiên Thể, Hover Tooltip, Camera Mượt & Luật Chặt Gỗ (`v2.10 – v2.11`)
- **Ưu tiên bắn Quái Bay trước (`Anti-Air Priority`):** Mọi Trụ có `can_hit_flying = true` (*Archer Tower, Arcane Spire, Dragon Spire, Frost Obelisk, Storm Pylon, Tax Bastion*), Cung thủ Garrison (`Archery Range`), và Auto-Hero (`Lyra`, `Sol`, `Bram`, `Seraphina`, cùng `Vanguard`/`Rogue` khi đứng trên Tường) luôn **ưu tiên nhắm Quái Bay** trước quái bộ trong tầm trước khi xét khoảng cách tới Thành.
- **Sprite 2.5D Volumetric cho Hero, Lính, Builder & Quái (`godot/assets/units_25d/`):** Bộ 20 sprite & sprite-sheet 4-frame được dựng khối nổi isometric (`40×40` cho đơn vị thường/Hero, `56×56` cho Xe Phá Thành, `72×72` cho Boss) kèm bóng đổ nghiêng theo Ngày/Đêm và vòng định vị dưới chân.
- **Icon Tài nguyên & `SpecMat` `16×16` tối giản:** Tách bộ icon gọn rõ cho Top HUD / Chi phí / Tooltip (`ico_gold`, `ico_wood`, `ico_stone`, `ico_mana`, `spec_*` đơn giản hóa) tách biệt khỏi bộ symbol chi tiết trong máy Gamble `4×5`.
- **UX/UI Liền Lạc & Thuần Symbol Kiểu Tabletop (`v2.16 – v2.18`):** Nâng cấp toàn bộ giao diện Godot (`ui_theme.gd`, `slot_reel_board.gd`, `battlefield_view.gd`, `main_ui.gd`) qua bộ asset [gen_ui_seamless_v216.py](file:///d:/workspace/PERSONAL/antigraivity/landlord/tools/gen_ui_seamless_v216.py): nền gạch da tím hoàng gia liền mạch (`ui_backdrop_tile.png`), thanh Top HUD hợp nhất một dải dùng **100% icon + số + 3 nút hành động thuần icon** (`ui_top_ribbon_9patch.png`), tủ Gamble Hoàng Gia gắn vương miện cánh đỏ kèm **bộ 3 ô chỉ số ở nóc tủ** (`[ico_remove]` trái · `[-Gold]` giữa · `[ico_reroll]` phải), đôi đuốc lửa (`gamble_header_full.png`), máng rơi xu (`gamble_chute_plate.png`), **vùng Relic tự do không khung chứa >8 Relic** (`ScrollContainer` + `HFlowContainer`), **8 nút Tab tạo hình & chất liệu khác biệt** (`3` tab trái `Gamble / Shop / Deck` + nút Thu gọn, bỏ tab Tax riêng, và `5` tab khay đáy), khung bản đồ cuộn giấy gấp góc trên trái (`ui_parchment_corner_tl.png`), và Tooltip mực đen viền màu phẩm cấp kèm sao/stat pixel.
- **Hoạt Ảnh Cartoon Tủ Gamble, Draft Lần Lượt Trái → Phải & Luồng Thuế Hợp Nhất (`v2.17 – v2.18`):** Tủ Gamble `4×5` co giãn nhịp nhàng quanh trục chân tủ theo phong cách **Squash-and-Stretch Cartoon** khi kéo cần gạt, nẩy nhịp dừng từng cột (`col_bounce`), kết thúc hẳn vòng quay & ăn mừng **`BIG WIN!`** / **`JACKPOT!!`** mới hạ **Cửa Chớp Draft 3 Thẻ dọc xuất hiện lần lượt từ trái sang phải (`0.05s / 0.19s / 0.33s`)**. Đến kỳ Thuế (mỗi 5 màn), chính tủ Gamble hiển thị luồng liền mạch **Đóng Thuế (`TAX`) → Chọn 1/3 Symbol (`TAX_SYMBOL_DRAFT`) → Chọn 1/3 Relic (`TAX_DRAFT`) → Shop**.
- **Đơn Vị Nhà Quân Bảo Vệ Quanh Vị Trí Đặt Công Trình (`v2.18`):** Lính cận chiến (`Barracks`, `Paladin Keep`) và Cung thủ (`Archery Range`) đóng vòng phòng thủ `360°` ngay quanh chính tọa độ ô đất đặt công trình (`hall_pos`) và chủ động lao ra đánh quái áp sát Tường trong `1.15–1.20` ô.
- **Auto-Hero Tự Do Thủ Thành Phạm Vi Toàn Thành (`v2.19`):** Toàn bộ Hero (`tối đa 4 slot`) **không đứng cố định trên đỉnh Tường Thành nữa** mà đóng quân trong sân Thành Chủ (`home_pos`), **tự động chạy khắp toàn thành (`HERO_DEFENSE_TILES = 4.4` ô) chặn đánh cả quái bộ lẫn quái bay**: tướng `Melee` (`Vanguard`, `Rogue`) chủ động lao tới nghênh chiến quái áp sát tường/tràn thành và kích hoạt `SHIELD CHARGE!` / `PLUNDER FAN!` mọi nơi; tướng `Ranged` (`Lyra`, `Sol`, `Bram`, `Seraphina`) cơ động chọn tầm bắn & hỗ trợ toàn thành. Thả thẻ Hero từ Bench hay gắn Ngọc chỉ cần bấm vào Thành Chủ hoặc trực tiếp lên Hero (`Dock Auto-Heroes` hay trên bản đồ).
- **Điều Hướng Camera Mượt bằng phím Arrow (`← → ↑ ↓`) & Giữ Chuột Trái Kéo Xem Cụm (`v2.12`):** Bấm `← / →` xoay bản đồ `90°` theo animation nội suy góc liên tục (`360°` mượt mà), `↑ / ↓` zoom mượt; **giữ chuột trái trên chiến trường sẽ kéo (pan) mượt** sang xem từng cụm góc bản đồ (nhấn nhả ngắn vẫn chọn Trụ/Tường), kèm **nút `[◎ CENTER]` góc dưới trái** đưa góc nhìn lướt mượt về chính giữa Thành chủ.
- **Đồng Bộ `0` Thụ Động & Tỷ Lệ `%` Phá Hủy Tài Nguyên (`v2.13`):** Cả 3 ô tài nguyên nền (**`Forest`**, **`Stone Quarry`**, **`Mana Vein`**) đều có **sản lượng thụ động `= 0`**, chỉ sinh tài nguyên khi có **Thợ (`Lumberjack`, `Miner`, `Arcanist`, `Blacksmith`)** đứng kề khai thác theo tỷ lệ phá hủy **`45%` (`Forest/Quarry`) · `35%` (`Mana Vein`) · `50%` (`Blacksmith`)** (bảng đối chiếu chi tiết tại [Slot Symbols & Items v3.5](file:///d:/workspace/PERSONAL/antigraivity/landlord/docs/Concept_B_Slot_Symbols_And_Items_Design.md#L226-L241)).
- **Nhà Thương & Đội Cứu Thương Di Động (`Citadel Infirmary` — Layer 3 · `v2.14`):** Công trình hỗ trợ nội thành (`10G · 4 Gỗ · 3 Đá · 2 Mana`) khởi đầu **`2 × ★1` Cứu Thương di động**, chiêu mộ `+1`/Wave (`2G + 1 Mana`, tối đa `5` người). Cứu Thương tuần tra bán kính **`1.20` ô** trong thành tìm đồng minh `% HP` thấp nhất (Hero / Lính / Builder / Cứu Thương), tăng `+35%` (`+50%` ở `★3`) tốc độ hồi sinh Hero đang ngất; mỗi lần trị liệu tốn **`10 Mana`** (`Hồi = 22 × HệSốSao × (0.65 + 0.35 × Mana/MaxMana)`). Hết Mana `< 10` tự lùi về Nhà Thương nghỉ (`REST`) tới `>= 40% MaxMana`.
- **Quân Đồn Trú Quanh Nhà (`1.15–1.20` Ô), Tăng Quân Theo Wave (`Max 5`), Kinh Nghiệm `★1→★3` & Chống Quái Bay (`v2.14 – v2.18`):**
  - Mọi Nhà Quân (`Barracks`, `Archery Range`, `Paladin Keep`) khởi đầu **`2` lính** (`★1`), sống sót qua Wave được **giữ nguyên đội hình & sao**, đầu mỗi Wave sau chiêu mộ thêm `+1` tân binh (tối đa `5` quân/nhà, tốn upkeep Vàng + Mat).
  - Bộ binh (`Footman` / `Paladin`) đóng vòng quanh ô công trình (`hall_pos`) và tự động lao ra đánh quái bộ trong **`1.15–1.20` ô** tính từ công trình (`leash +0.25` ô); mọi đơn vị quân & Cứu Thương tích XP (`+3` đánh / `+8` heal / `+10` kết liễu / `+20–25` qua Wave) để thăng cấp **`★2` (`60 XP`, `1.45×`) → `★3` (`160 XP`, `2.10×`)**.
  - **Chống Bay (`Anti-Air Relief`):** Giảm tốc `Bat Rider` (`90 → 62`), Tường nguyên làm chậm bay `-30%` (`2.0s`), Thành Chủ tự bắn phòng không (`18 PHYS / LIGHT · 1.2s · 1.80` ô), thêm Công sự `L1` **`Sky Net Trap`** (`5G + 3 Gỗ · 4 lần bắn`) kéo quái bay xuống đất `3.5s` (`-60%` tốc độ, bị cận chiến & Pháo Đá đánh trúng), kèm huy hiệu **`AIR`** trên khung Wave khi màn có quái bay.
  - **Kinh Tế `SpecMat` & Ưu Tiên Builder (`v2.14`):** Màn Thuế Mini-Boss (`5, 10, 15, 20, 25`) rớt thêm **`+1` `SpecMat` ngẫu nhiên**; Đội Builder ưu tiên tuyệt đối lệnh **Xây mới / Dựng tường** trước lệnh **Sửa chữa**, và khi rảnh sẽ tự đi sửa công trình/tường hỏng `< 85% HP` (trừ tài nguyên chuẩn).

---

## 9. Kiến Trúc Kỹ Thuật Đa Quốc Gia Trên Godot 4.7.2 (GDScript)

### 9.1. Kiến trúc Data-Driven Plug-in cho 3 Quốc gia
Toàn bộ dữ liệu Quốc gia được tách thành dữ liệu dùng chung trong `godot/scripts/data/game_data.gd` (chạy hoàn toàn bằng `RefCounted` để kiểm thử Headless siêu nhanh):
- Chặng 1 triển khai trọn vẹn **Quốc gia 1 (*Vương Quốc Aethel*)** theo schema `Mat-A/B/C + Gold + 5 SpecMat`, sẵn khung mở rộng cho Quốc gia 2 (*Liên Minh Bánh Răng*) & Quốc gia 3 (*Đô Thị Tân Kỷ Nguyên*).

### 9.2. Tách 3 Động cơ thuần (`RefCounted`) & Pipeline Đồ Họa Crisp Pixel Art
1. **`SlotEngine` (`godot/scripts/engine/slot_engine.gd`):** Xáo Deck theo Seeded RNG (`Deck > 20` bốc ngẫu nhiên 20 lá), xử lý Pass 0–4, lưu `breakdown[]` cho từng ô & `item_impacts` cho từng Item, xuất `SpinResult` (tổng Vàng, `Mat-A/B/C`, `SpecMat`, thẻ rơi Bench, kích hoạt Tường/Buff).
2. **`BattleEngine` (`godot/scripts/engine/battle_engine.gd`):** Mô phỏng Phòng Tuyến 3 Lớp (`840×440`), quái Flood, Tường phân đoạn (`Repair-Over-Time` & `Breach Repair Lock`), 6 Auto-Heroes 2 trạng thái (`Trên Tường` vs `Thành Vỡ Cận Chiến`), Ma trận Khắc Hệ + 6 Phản Ứng Nguyên Tố, hỗ trợ Slow-mo `0.25×` khi mở `4×5` giữa Wave.
3. **`RunState` (`godot/scripts/engine/run_state.gd`):** Quản lý toàn bộ vòng lặp Run, Kinh tế 3 tầng, Bench/Auto-Merge (`+8G/+20G`), Ngọc, Thuế/Nợ 3 kỳ/Bán tháo 50%, Draft & Shop.
4. **Pipeline Đồ Họa & Chiến Trường Trung Tâm 2.5D (`Zoom/Pan 360°` + Thời Tiết Động):**
   - Bản đồ thảo nguyên mở **`768×512` native (`1536×1024` thế giới chơi thực — hỗ trợ Zoom cuộn chuột & Pan tự do)** không chia đường lane thẳng cứng, đặt **Thành Trì Trung Tâm 2.5D (`aethel_citadel_25d.png`) + vòng tường thành 4 mặt & 4 Pháo đài góc** ngay giữa bản đồ đón quái tràn 360°, kết hợp **Hệ thống Thời tiết động (`Sunny / Rain / Storm / Dusk / Snow`)**, Y-Sort, bóng đổ Đông Nam và **Máy Gamble `4×5` thuần Icon** quay cuộn dọc hoạt hình.
   - Đồng bộ toàn bộ PNG tĩnh + Sprite-Sheet `128×32` từ `approved_assets/aethel/` sang `godot/assets/` qua `tools/sync_godot_assets.ps1`, hiển thị Nearest-Neighbor (`default_texture_filter=0`).

### 9.3. Ánh xạ Kiến trúc Godot 4.7.2

| Thành phần Hệ thống | Triển khai thực tế trên Godot `4.7.2` (`godot/`) |
| :--- | :--- |
| `GameData` & Schema | `godot/scripts/data/game_data.gd` (`RefCounted`) |
| `SlotEngine` (`4×5` Pass 0–4) | `godot/scripts/engine/slot_engine.gd` (`RefCounted`) |
| `BattleEngine` (`3 Lớp + Flood`) | `godot/scripts/engine/battle_engine.gd` (`RefCounted`) |
| `RunState` (`Tax / Shop / Merge`) | `godot/scripts/engine/run_state.gd` (`RefCounted`) |
| Chiến Trường & Animation | `godot/scripts/ui/battlefield_view.gd` (`Control._draw`, `Nearest`, `128×32` 4-frame sheets) |
| UX/UI `v6` (`35% / 65%`) | `godot/scenes/main.tscn` + `godot/scripts/ui/main_ui.gd` |

---

## 10. Trạng Thái Hiện Tại & Lộ Trình Thực Hiện Tiếp Theo
1. **Đã duyệt & cập nhật Thiết Kế `v2.19 / v3.5 / v1.5`:** **3 Map × 25 màn Horde Flood Siege**, **Auto-Hero cơ động tự do toàn thành (`4` Champion Slots, bỏ hẳn đứng trên tường)**, **Tủ Gamble co giãn Cartoon Squash/Stretch + header 3 ô (`Remove | Gold | Reroll`), đợi quay xong mới thả 3 thẻ lần lượt từ trái sang phải, khoang Relic tự do >8 món, gộp Thuế → Chọn Symbol → Chọn Relic ngay trên tủ Gamble**, **Nhà Quân phòng thủ xung quanh vị trí đặt nhà (`1.15–1.20` ô)**, **Huy hiệu Wave PNG Ngày/Đêm + Đám mây Pixel + Nút Center thuần Icon**, **Vanguard Shield Charge `0.85` ô mượt**, **Đội quân `Max 5` + XP `★1→★3`**, và **Mini-Boss Thuế rớt `SpecMat`**.
2. **Đang triển khai & kiểm thử trực tiếp trên Godot `4.7.2` (`godot/`):** Toàn bộ Engine (`SlotEngine`, `BattleEngine`, `RunState`), UX/UI `v6`, trình mô phỏng kinh tế `economy_balance_sim.gd`, hệ thống Telemetry Playtest JSONL + Analyzer và 8 suite unit tests headless (`tests/run_tests.gd`) đã chạy xanh.
3. **Balance Pass `v2.21` (sau Playtest 14 Wave):**
   - **Gamble & Thuế:** Tài nguyên khởi đầu **`40G / 20 Gỗ / 20 Đá / 10 Mana`**; giới hạn **`2` lượt quay/Wave** (`3` ở Kỳ 5+, Lucky Hourglass `+1`); phí quay tăng dần theo Kỳ (`1/1/2/2/3/4G`); bảng Thuế tăng lên `45 / 95 / 165 / 260 / 380G` (+`110G`/kỳ sau); nâng ngưỡng Jackpot `>= 38` / Big `>= 18`.
   - **Vàng rơi quái:** Giảm vàng rơi trên quái thường (Goblin `40%` rơi `1G`, Rebel/Bat `1G`, Knight/Mage `3G`, Ram `6G`, Boss `30G`).
   - **Hero & Nhà Quân:** Hero Melee giáp nặng (`Vanguard`) chạy **`40 px/s`**, Light Melee (`Rogue`) `54 px/s`, Ranged `46–50 px/s`; tầm tuần tra `HERO_DEFENSE_TILES = 3.2` ô; `ASPD` Hero giảm `~25%`, Vanguard đánh lan tối đa **2 mục tiêu** (`42px`). Nhà Quân khởi đầu **`1` lính** (max **`4`**, riêng Infirmary max **`3`** Y tá, hồi `14 HP` / CD `1.8s`), nâng sao cần `90 / 240 XP` (`×1.28 / ×1.60`); tuyển thêm lính qua wave tạm giữ **0 tài nguyên** để playtest tiếp.
   - **Xây / Sửa & Quái Scaling:** Thời gian xây tăng (`5–6s` bẫy, `9–11s` trụ cơ bản, `14s` trụ nâng cao, `15s` dựng lại tường), thợ phụ cộng `+30%`, **bỏ sửa từ xa (`0.0×`)** khi thợ chưa tới công trình, Auto-Repair chỉ kích hoạt khi `< 65% HP`. Quái scale **`HP × 1.13^(stage-1)`**, **`ATK +6%/stage`**, và `Siege Ram` xuất hiện từ **Stage 12**.
4. **Cơ chế Quay Không Giới Hạn & Mốc Thưởng `8 / 16 / 32 / 64+` (`v2.22`):**
   - **Bỏ trần lượt quay cố định:** Người chơi có thể quay **không giới hạn** cả ở `PREP` lẫn giữa `COMBAT` miễn đủ Vàng (`can_spin()`).
   - **Chi phí quay lũy tiến theo Wave** (`spins_used = k`, reset về giá cơ sở mỗi khi qua Wave mới): `cost(k) = round(base_cycle × 1.45^k) + 2k` với `base_cycle` theo Kỳ Thuế 1→5 = **`4G / 7G / 11G / 16G / 22G`** (Kỳ 6+: `29 + 8×(cycle-6)`).
   - **Cập nhật 3 Relic liên quan:** *Golden Gear* (lượt đầu mỗi Wave miễn phí `0G`, các lượt sau `-25%` phí); *Lucky Hourglass* (hạ hệ số tăng phí từ `1.45×` xuống **`1.32×`**); *Double Ledger* (**mỗi lượt thứ 4** trong Wave hoặc bội số 4 được **`×2` Vàng**).
   - **Mốc Lượt Quay Ngẫu Nhiên (`8 → 16 → 32 → 64`, sau đó lặp mỗi `+32`: `96, 128...`):** Hiển thị tiến độ `total_spins / next_milestone` trên HUD. Khi chạm mốc, roll độc lập **Roll A (Chọn Relic 3-chọn-1 trên tủ Gamble)** và **Roll B (Rớt Đồ)**:
     - Mốc `8`: `35%` Relic / `60%` Loot (`40%` Gem · `30%` SpecMat · `20%` Unit ★1 · `10%` Token)
     - Mốc `16`: `50%` Relic / `75%` Loot (`35%` SpecMat · `30%` Gem · `25%` Unit ★1 · `10%` 2× Token)
     - Mốc `32`: `70%` Relic / `90%` Loot (`35%` Unit ★1 ưu tiên trùng để Merge · `30%` SpecMat VR/L · `25%` Gem · `10%` 2× Token)
     - Mốc `64+` (mỗi `+32`): `85%` Relic / `100%` Loot (`40%` Unit ★1 ưu tiên Merge · `35%` SpecMat VR/L · `25%` Gem)
   - **Pity chống hụt hẫng:** Mỗi lần trượt Roll A tự cộng **`+20%`** (tối đa `+60%`) vào Roll A của mốc kế tiếp; nếu ở một mốc trượt cả A lẫn B sẽ nhận thưởng an ủi **`+12G & +1 Reroll Token`**.
5. **Tối Ưu Mechanic Tường Thành, Builder & Kinh Tế (`v2.23`):**
   - **Rào chắn vật lý Tường Thành nguyên vẹn (`_is_blocked_by_intact_wall`):** Bộ binh cận chiến (`Footman`, `Paladin`) đứng trong thành **không được đánh xuyên hoặc đi xuyên qua tường chưa vỡ** — chỉ giao chiến khi quái lọt vào thành hoặc tường bị phá (`breached`); lính bắn xa (`Archer`) & Trụ vẫn bắn qua tường bình thường. Hero Melee (`Vanguard`, `Rogue`) không chém xuyên tường mà phải **chạy qua cổng thành** nếu muốn ra ngoài đánh chặn (và chịu sát thương công bằng khi ở ngoài).
   - **Chống lạm phát Gamble Kỳ 2+:** Giảm Vàng phụ của nhóm Worker khai thác (`Lumberjack +1G`, `Miner +1G/+2G`, `Arcanist +1G/+2G`, `Blacksmith +1G/+2G` và chỉ `+1G` perm tối đa `12G` khi đập vỡ), hạ `Sunstone` `×3 → ×2`, `Double Ledger` đổi thành **`+50%` Vàng tối đa `+35G`** mỗi lượt 4, đặt trần nhân ô `mult_gold <= 4.0`. Nâng `base_cycle` quay lên **`5 / 9 / 14 / 20 / 28G`** (tăng `1.50×`, *Lucky Hourglass* `1.36×`), Thuế **`55 / 120 / 220 / 350 / 500G`**, ngưỡng `BIG >= 25` / `JACKPOT >= 55`.
   - **Auto-Repair an toàn & Builder:** Tăng HP Builder lên **`115 HP`** (chi phí thuê `20 + 6×n`), trong pha `COMBAT` Auto-Repair bỏ qua các công trình/tường có quái bộ đứng trong bán kính **`70px`** (tránh thợ tự lao ra chết).
   - **Độ mượt đầu game:** Cả **Wave 1 và Wave 2 đều là `DAY`** (Đêm bắt đầu từ **Wave 3**), giảm `Rebel` Wave 2 từ `8 → 4` con.
