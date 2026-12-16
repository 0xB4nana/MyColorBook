# SPIN OF THE CITY LORD — Thiết Kế Chiến Dịch 3 Map, Kinh Tế Thành Trung Tâm 360°, Máy Gamble 4×5, 46 Symbols & 35 Items (v3.5)

> **Trạng thái:** Bản Thiết Kế Đã Khóa Deckbuilder `v3.5` *(Đã chốt **Phương án A — Hero Đóng Đồn 100% Tự Động** & **Đồng bộ 3 Nguồn Tài Nguyên `0` Thụ Động + Tỷ lệ % Chặt/Đập Phá Hủy `v2.13`**, chi tiết thiết kế Tường, Công sự, Hero & Khắc hệ xem tại [Concept_B_Combat_Walls_Heroes_And_Counters_Design.md](file:///d:/workspace/PERSONAL/antigraivity/landlord/docs/Concept_B_Combat_Walls_Heroes_And_Counters_Design.md))*  
> **Tham chiếu gốc:** *Luck be a Landlord* Fandom Wiki ([Items](https://luck-be-a-landlord.fandom.com/wiki/Items) · [Symbols](https://luck-be-a-landlord.fandom.com/wiki/Symbols) · [Rent](https://luck-be-a-landlord.fandom.com/wiki/Rent) · [Essences](https://luck-be-a-landlord.fandom.com/wiki/Essences))  
> **Liên kết đồng bộ:** [Concept_B_CityLord_GDD.md](file:///d:/workspace/PERSONAL/antigraivity/landlord/docs/Concept_B_CityLord_GDD.md) · [LOCAL_HANDOFF.md](file:///d:/workspace/PERSONAL/antigraivity/landlord/LOCAL_HANDOFF.md)

---

## 1. Cấu Trúc Chiến Dịch 3 Map × 20–30 Màn & Chiến Trường Horde/Flood Siege

Bổ sung quan trọng nhất ở phiên bản `v3.0` là chuyển từ chế độ ngắn 6 màn đường cố định sang **Chiến dịch Roguelite dài hơi 3 Map**, chiến trường **Flood / Horde đa hướng** và **Trụ/Tường Thành tiêu hao có thanh máu**:

### 1.1. Nhịp Chiến Dịch 3 Map (60–90 Màn, Đề Xuất Chuẩn 25 Màn / Map = 75 Màn)
| Hạng mục | Quy luật đã chốt |
| :--- | :--- |
| **Quy mô Run** | **3 Map lớn** (VD: *Map 1: Biên Thùy Rừng Thông* · *Map 2: Thung Lũng Tro Tàn* · *Map 3: Hắc Thành Hoàng Gia*), mỗi Map có **20–30 màn thủ thành** (đề xuất chuẩn **25 màn/Map**, cấu hình linh hoạt trong dữ liệu). |
| **1 Wave = 1 Màn** | Mỗi màn là **1 Wave tràn quái lớn** có **đồng hồ / Cooldown chuẩn bị & nhịp màn** rõ ràng. |
| **Chu kỳ Thuế (Tax) & Shop** | Mỗi **`5` màn** tạo thành **1 Kỳ Thuế** *(tức `4–6` Kỳ Thuế mỗi Map)*: cuối màn thứ 5 có **Mini-Boss**, qua màn sẽ đóng **Tax**, nhận **Draft Item** và mở **Shop Thành Phố**; riêng màn cuối mỗi Map (`Màn 25 / 50 / 75`) là **Map Boss lớn**! *(Giữa từng màn lẻ vẫn có Pha Chuẩn bị + Post-Spin Draft Symbol + Sửa/Xây/Nâng Trụ).* |
| **Chuyển Map Giữ Nguyên Deck & Items** | Khi vượt qua **Map 1 → Map 2 → Map 3**, **TOÀN BỘ Symbols trong Deck & Items đang sở hữu được GIỮ NGUYÊN 100%** để tiếp tục tích lũy sức mạnh đường dài *(Tường Thành & Trụ phòng thủ dựng mới theo địa hình từng Map)*. |
| **Luật Deck Không Giới Hạn (`> 20` ô)** | Bỏ hoàn toàn giới hạn `< 20` ô ở mọi Symbol sinh sản (*Mỏ Đá Sâu, Lều Kiểm Lâm, Vua Midas, Xưởng Chế Tác...*). Khi tổng số Symbol trong Deck **`> 20` ô**, mỗi lượt Spin sẽ **bốc ngẫu nhiên 20 lá** đặt lên lưới `4×5` *(trừ tối đa 2 ô đang Khóa bởi Xúc Xắc Bạc)*. |

### 1.2. Chiến Trường Quái Flood & Hệ Thống Tường Thành / Trụ Tiêu Hao
- **Quái Flood (Horde) số lượng lớn — KHÔNG theo tuyến đường cố định:** Quái xuất hiện theo từng đợt lũ tràn từ nhiều hướng / rìa bản đồ, tự tìm đường công phá các **Trụ tiền tiêu** và **Tường Thành bảo vệ Thành Chủ**.
- **Tường Thành & Trụ là Đơn Vị Tiêu Hao (Destructible Siege Units):**
  - Mỗi đoạn **Tường Thành** và từng **Trụ** đều có đầy đủ chỉ số chiến đấu: **`HP` (thanh máu)**, **`Armor` (Giáp vật lý)**, **`MagicRes` (Kháng phép)**, **`ATK / ASPD / Range`**, và **`Element` (Hệ nguyên tố)**.
  - Quái đánh sập Trụ tiền tiêu sẽ **phá hủy vĩnh viễn Trụ đó trên sân** (trừ khi có Item thu hồi phế liệu); nếu đục thủng Tường Thành sẽ tràn vào trừ **City HP**.
  - **Kinh tế Sửa chữa theo thời gian (Repair-Over-Time under fire):** Khi bấm sửa Trụ hoặc Tường Thành, công trình sẽ được **hồi máu dần theo thời gian** chứ **không hồi ngay lập tức**:
    - Chi phí dự kiến: **`3 Vàng + 3 Gỗ`** *(hoặc `3G + 3 Đá` cho Tường Đá/Trụ nặng)* để bắt đầu sửa **`30% Max HP`** trong **`5 giây`** (`+6% Max HP / giây`).
    - **Trong lúc đang sửa vẫn chịu sát thương bình thường:** Tốc độ hồi thực tế bằng `Tốc độ sửa - Sát thương nhận vào (DPS)`. Nếu đang bị quái Flood đánh dồn dập, tổng HP hồi được sẽ **thấp hơn `30%`**, và nếu **`Incoming DPS > Repair/s` thì công trình vẫn tụt máu, thậm chí bị phá hủy ngay trong lúc đang sửa!**
- **Ma Trận Khắc Chế / Khắc Hệ (Counter Matrix):**
  - Quái Flood chia rõ nhóm khắc chế bắt buộc: *Goblin Bầy Đông* (yếu trước **AoE Pháo Đá / Hỏa**), *Kỵ Sĩ Giáp Sắt* (`60%` Giáp Vật Lý, yếu trước **Tháp Phép / Độc**), *Pháp Sư Hắc Ám* (Kháng Phép, hồi máu cho đàn, yếu trước **Tháp Cung / Vật Lý + Ánh Sáng**), *Dơi Bay* (bỏ qua Tường Thành, yếu trước **Cung / Lôi Đài**), *Xe Phá Thành & Boss* (`×2.5 DMG` lên Tường Thành, yếu trước **Băng Làm Chậm + Độc Phá Giáp**).

### 1.3. Vai Trò Của Hero Trong Chế Độ Flood Tổng Lực *(ĐÃ CHỐT — Phương Án A: 100% Tự Động)*
- **Đã khóa Phương án A (Hero Đóng Đồn Trên Tường / Gắn Trụ · `100% Tự Động`):** Toàn bộ trận đấu **không điều khiển tay Hero** — người chơi chỉ đặt Hero từ Bench vào chốt trên Tường Lớp 2, Merge `★1→★3` và gắn Ngọc. Hero tự chọn mục tiêu ưu tiên, tự tỏa Hào Quang buff cụm Tường/Trụ, và tự tung **Smart Auto-Cast Skill**. Chi tiết toàn bộ 6 Hero, Tường Thành, 5 Công sự & Ma trận Khắc hệ xem tại [Concept_B_Combat_Walls_Heroes_And_Counters_Design.md](file:///d:/workspace/PERSONAL/antigraivity/landlord/docs/Concept_B_Combat_Walls_Heroes_And_Counters_Design.md).

---

## 2. Nền Kinh Tế 3 Tầng & 5 Vật Liệu Đặc Biệt (`SpecMat 1..5`)

| Tầng tài nguyên | Tên gọi (Aethel) | Nguồn thu chính | Công dụng |
| :--- | :--- | :--- | :--- |
| **1. Tiền Tệ** | **Vàng** (`Gold`) | • **Vòng quay `4×5`**<br>• **Giết quái Flood & Boss**<br>• Bán tháo (`50%`) | Quay (`1G`), **chi phí bắt buộc cùng Gỗ/Đá/Mana để Xây, Sửa & Nâng Trụ**, mua Shop, và đóng **Thuế định kỳ**. |
| **2. Vật Liệu Cơ Bản** | **Gỗ** · **Đá** · **Mana** | • **Vòng quay `4×5`** *(Rừng, Quặng, Mạch Mana, Xưởng...)* | **Xây Trụ (`★1`)**, **Sửa Tường Thành/Trụ** và **Nâng cấp (`★1 → ★2 → ★3`)** cùng với Vàng. |
| **3. Vật Liệu Đặc Biệt** | **5 Khoáng Tinh (`SpecMat`)** | • **Vòng quay `4×5`** (`Lò Tinh Luyện`, `Rương Hoàng Gia`, `Lò Rèn Cổ Đại`)<br>• **Xuất hiện ngẫu nhiên ở Shop**<br>• **Rơi chắc chắn khi Giết Boss** | **Đột phá Trụ Cơ bản lên `★3`** hoặc **Chế tạo / Nâng cấp 5 Trụ Nâng Cao** (song song với đường Auto-Merge!). |

- **5 Vật Liệu Đặc Biệt (`SpecMat 1..5`):** *Hỏa Tinh (`R` · 22G)* · *Lõi Băng Vĩnh Cửu (`R` · 22G)* · *Tinh Thể Sấm Sét (`VR` · 32G)* · *Thép Thánh Quang (`VR` · 32G)* · *Ấn Chú Hoàng Gia (`L` · 45G)*.
- **Ví dụ chi phí Xây / Sửa / Nâng Trụ Cơ bản:**
  - *Tháp Cung Thủ:* Xây `★1` = `4 Gỗ + 6G` · Lên `★2` = `6 Gỗ + 2 Đá + 12G` · Lên `★3` = `10 Gỗ + 4 Đá + 24G + 1 Tinh Thể Sấm Sét`.
  - *Sửa Tường Thành / Trụ (theo thời gian):* Tốn **`3 Vàng + 3 Gỗ`** *(hoặc Đá)* để sửa **`30% Max HP` trong `5s`** (`+6%/s`) — **trong lúc sửa vẫn nhận sát thương bình thường**, nếu `DPS > tốc độ sửa` công trình vẫn mất máu hoặc bị phá hủy!

---

## 3. Tái Tính Toán Trọng Số 5 Phẩm Cấp (`C → Legend`) Cho 3 Map (60–90 Màn)

Vì **Deck Symbols & Items giữ nguyên xuyên suốt 3 Map (tới 75–90 màn)**, nếu đồ hiếm ra quá sớm ở Map 1 sẽ mất cảm giác tăng tiến, còn nếu tăng vĩnh viễn quá dễ ở `C/U` sẽ bị vỡ số liệu ở Map 3. Vì vậy, trọng số 5 phẩm cấp được chia theo **4 Giai Đoạn Chiến Dịch**:

| Phẩm cấp | Mã & Màu | Map 1 Đầu *(M1–10)* | Map 1 Cuối *(M11–25)* | Map 2 *(M26–50)* | Map 3 *(M51–75)* | Giá Shop Item |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| **1. Common** | `C` — Xám bạc | **`68%`** | **`52%`** | **`36%`** | **`22%`** | `15–20G` |
| **2. Uncommon** | `U` — Xanh lục | **`25%`** | **`30%`** | **`32%`** | **`28%`** | `24–30G` |
| **3. Rare** | `R` — Lam ngọc | **`6%`** | **`14%`** | **`22%`** | **`28%`** | `34–42G` |
| **4. Very Rare** | `VR` — Tím hoàng gia | **`1%`** | **`3.5%`** | **`8%`** | **`16%`** | `48–58G` |
| **5. Legend** | `L` — Vàng cam rực | **`0%`** | **`0.5%`** *(+ Boss M25)* | **`2%`** *(+ Boss M50)* | **`6%`** | `70–85G` |

> **Nguyên tắc cân bằng đường dài 3 Map:**
> - **Nhóm `C / U`:** Tạo nền Gỗ/Đá/Xu/Mana, sửa Tường Thành và mở khóa combo cơ bản trong 25 màn Map 1.
> - **Nhóm `R`:** Bắt đầu có Spawner ngẫu nhiên (`Lều Kiểm Lâm`, `Mỏ Đá Sâu`), đúc Vật Liệu Đặc Biệt (`Lò Tinh Luyện`), và giảm Thuế (`Quý Tộc Thu Mua`).
> - **Nhóm `VR / L`:** Chứa các động cơ **tăng trưởng vĩnh viễn không trần (`Thợ Rèn` lên `VR`, `Cây Thế Giới` lên `L`, `Lò Rèn Cổ Đại` `L`)** để sức mạnh người chơi đuổi kịp độ trâu của quái Flood ở Map 2 & Map 3!

---

## 4. Bảng Tổng Hợp 46 Symbols Đã Tái Cân Bằng (`11C · 12U · 12R · 7VR · 4L`)

- **Starter Deck 7 Ô Mới *(100% Common, bỏ `Thợ Rèn` lên `VR`)*:** `2× Khu Rừng (C)` · `1× Mầm Cây (C)` · `1× Quặng Đá (C)` · `1× Đồng Xu Vàng (C)` · `1× Tiều Phu (C)` · `1× Thợ Đào Mỏ (C)`.
- **Kiểm đếm chuẩn xác:** **`11 Common` + `12 Uncommon` + `12 Rare` + `7 Very Rare` + `4 Legend` = `46 Symbols`**.

### Nhóm 1 — Rừng & Sinh Thái Tăng Trưởng (7 Symbols: `3C · 1R · 2VR · 1L`)
| # | Tên Symbol | TT | Rarity | Nền | Cơ chế & Tác động (Đã cập nhật v2.11 — Tiều Phu Chặt Gỗ) |
| :-: | :--- | :---: | :---: | :--- | :--- |
| 1 | **Khu Rừng** *(Forest)* | `[ĐÃ CÓ]` | `C` | `0` *(đứng chờ)* | Không tự sinh Gỗ thụ động; khi kề **Tiều Phu (`Lumberjack`)** có **45% tỷ lệ bị chặt phá (`Destroy`) để thu `+5 Gỗ +2G`** (kèm `25%` rơi `1 Mầm Cây`), `55%` còn lại thu `+3 Gỗ +2G` giữ nguyên rừng. |
| 2 | **Mầm Cây** *(Sapling)* | `[ĐÃ CÓ]` | `C` | `0` | Sau `⏳2` lượt, **bình thường biến `100%` thành `Khu Rừng` (`C`)**. **Chỉ khi nằm kề `Thái Dương Thạch` (`VR`)** lúc nở mới kích hoạt tỷ lệ **`50%` ra `Khu Rừng` / `50%` đột biến thành `Rừng Cổ Thụ` (`VR`)**! |
| 3 | **Tiều Phu** *(Lumberjack)* | `[ĐÃ CÓ]` | `C` | `+1G` | Kề `Khu Rừng`: `+3 Gỗ +2G` (**45% chặt phá** lấy `+5 Gỗ +2G` + `25%` rơi `Mầm Cây`); thu hoạch `Rừng Cổ Thụ` kề **`+5 Gỗ +3G`** (không phá hủy `VR`); thu hoạch `Cây Thế Giới` **`+6 Gỗ +5G`**. |
| 4 | **Lều Kiểm Lâm** *(Forester Hut)* | `[MỚI]` | **`R`** *(chỉnh từ U)* | `+1G` | Mỗi lượt xuất hiện có **tỷ lệ `40%` ngẫu nhiên** gieo thêm `1 Mầm Cây` vào Deck **(vẫn thêm vào kể cả khi Deck `> 20` ô!)**. |
| 5 | **Rừng Cổ Thụ** *(Ancient Forest)* | `[ĐÃ CÓ]` | **`VR`** *(chỉnh từ R)* | `+2G` | Nở hiếm từ Mầm Cây hoặc bốc `VR`; Tiều Phu kề thu hoạch `+5 Gỗ +3G` (không phá hủy); **tăng `+5% HP tối đa` cho Tường Gỗ & Trụ Cung khi hiện diện**. |
| 6 | **Thái Dương Thạch** *(Sunstone)* | `[MỚI]` | **`VR`** *(chỉnh từ R)* | `+4G` | Nhân **`×3`** sản lượng mọi `Khu Rừng / Mầm Cây / Rừng Cổ Thụ / Tiều Phu` kề 8 hướng; giúp `Mầm Cây` kề khi nở có tỷ lệ **`50/50` đột biến thành `Rừng Cổ Thụ` (`VR`)**. |
| 7 | **Cây Thế Giới** *(World Tree)* | `[MỚI]` | **`L`** *(lên từ VR)* | `+5 Gỗ +5G` | Mỗi `Khu Rừng / Rừng Cổ Thụ` kề cộng **`+1 Gỗ +2G` vĩnh viễn** cho Cây Thế Giới; **toàn bộ Trụ trên chiến trường tăng `+12%` Tầm bắn & hồi `3% HP/s` trong màn**! |

### Nhóm 2 — Khai Khoáng, Lò Rèn & Vật Liệu Đặc Biệt (8 Symbols: `2C · 2U · 2R · 1VR · 1L`)
| # | Tên Symbol | TT | Rarity | Nền | Cơ chế & Tác động (Đã sửa theo góp ý của anh) |
| :-: | :--- | :---: | :---: | :--- | :--- |
| 8 | **Quặng Đá** *(Quarry)* | `[ĐÃ CÓ]` | `C` | `0` *(đứng chờ)* | Không tự sinh Đá thụ động; khi kề `Thợ Đào Mỏ (45%)` hoặc `Thợ Rèn (50%)` sẽ được khai thác & có tỷ lệ đập vỡ thưởng lớn. |
| 9 | **Thợ Đào Mỏ** *(Miner)* | `[MỚI]` | `C` | `+1G` | Kề `Quặng Đá`: `+3 Đá +3G` (**45% đập vỡ** lấy `+5 Đá +5G` & `25%` thêm `Mạch Mana`). Kề `Mạch Mana`: `+2 Mana +3G` (**35% đập vỡ** lấy `+4 Mana +6G`). |
| 10 | **Mạch Mana** *(Leyline)* | `[ĐÃ CÓ]` | `U` | `0` *(đứng chờ)* | Không tự sinh Mana thụ động; được `Pháp Sư (35% hút cạn)`, `Thợ Đào Mỏ (35% đập vỡ)` & `Thợ Rèn (50% tinh luyện)` khai thác theo `%` phá hủy. |
| 11 | **Lò Nung Đá Tường** *(Masonry Kiln)* | `[MỚI]` | `U` | `+2 Đá` | Mỗi `Quặng Đá` kề cộng thêm `+1 Đá` (không phá hủy) và **tự động sửa `+8% HP` cho Tường Thành hư hại nhất** khi Spin! |
| 12 | **Mỏ Đá Sâu** *(Deep Mine)* | `[ĐÃ CÓ]` | `R` | `+1G` | **Tỷ lệ random không cố định 2 lượt:** mỗi lần xuất hiện trên bàn có **`40%` đẻ `+1 Quặng Đá`** và **`8%` đẻ `+1 Mạch Mana`** vào Deck *(kể cả khi `> 20` ô)*. |
| 13 | **Lò Tinh Luyện** *(Refinery)* | `[MỚI]` | `R` | `+2G` | Đứng kề ít nhất `1 Quặng Đá` **VÀ** `1 Mạch Mana` → **tiêu hủy cả 2 (`100%`) để đúc ngay `1` Vật Liệu Đặc Biệt (`Hỏa Tinh` hoặc `Lõi Băng`) + `8G`**! |
| 14 | **Thợ Rèn** *(Blacksmith)* | `[ĐÃ CÓ]` | **`VR`** *(chỉnh từ U)* | `+2G` | Đập `Quặng Đá` (**50% phá hủy**: `+5 Đá +5G` vs `+3 Đá +3G`, `+1G` perm) / `Mạch Mana` (**50% phá hủy**: `+5 Mana +6G +2G` perm vs `+3 Mana +4G +1G` perm); nhân `×2G` Xu kề; mở `Hòm Châu Báu` & `+5% DMG` Trụ! |
| 15 | **Lò Rèn Cổ Đại** *(Ancient Forge)* | `[MỚI]` | `L` | `+6G +2 Đá` | Mỗi lượt xuất hiện có **`45%` tỷ lệ rèn `1 Vật Liệu Đặc Biệt (R/VR/L)`** vào kho, đồng thời cộng **`+2G` vĩnh viễn** cho toàn bộ `Thợ Rèn` có mặt trên bàn! |

### Nhóm 3 — Ngân Khố, Thương Mại & Hoàng Gia (7 Symbols: `2C · 1U · 2R · 1VR · 1L`)
| # | Tên Symbol | TT | Rarity | Nền | Cơ chế & Tác động |
| :-: | :--- | :---: | :---: | :--- | :--- |
| 16 | **Đồng Xu Vàng** *(Gold Coin)* | `[ĐÃ CÓ]` | `C` | `+2G` | Nguồn Vàng cơ bản; được Thợ Rèn, Kho Bạc & Vua Midas nhân mạnh. |
| 17 | **Dân Làng** *(Peasant)* | `[ĐÃ CÓ]` | `C` | `+1G` | Nhân lực cơ bản; nâng bởi *Học Viện Công Dân* hoặc tỉa bằng *Removal Token*. |
| 18 | **Thương Gia Chợ** *(Merchant)* | `[ĐÃ CÓ]` | `U` | `+2G` | Cộng `+2G` cho mỗi **loại Tài nguyên khác nhau** kề 8 hướng. |
| 19 | **Kho Bạc Thành** *(Treasury)* | `[ĐÃ CÓ]` | `R` | `+4G` | Nhân **`×2 Vàng`** toàn bộ các ô ở **4 hướng trực giao**. |
| 20 | **Quý Tộc Thu Mua** *(Noble Patron)* | `[MỚI]` | `R` | `+4G` | Nằm ở lượt cuối trước ngày đóng Tax → **giảm `-10%` Thuế Tax** (tối đa `-30%`), hoặc kích thưởng nếu cạnh Kho Bạc. |
| 21 | **Vua Midas** *(King Midas)* | `[MỚI]` | `VR` | `+4G` | Mỗi lượt xuất hiện **luôn đúc `+1 Đồng Xu Vàng` vào Deck (kể cả khi Deck `> 20` ô — sẽ random khi quay!)** & biến mọi `Xu Vàng` kề thành **`×3G`**! |
| 22 | **Vương Miện Thành Chủ** *(Lord's Crown)* | `[MỚI]` | `L` | `+10G` | **Độc Tôn:** Nếu là bản sao duy nhất trên bàn, nhân **`×2G` toàn bộ 8 ô xung quanh** & dựng **Lá Chắn Hoàng Kim (`+150 Shield`)** bảo vệ Tường Thành! |

### Nhóm 4 — Mũi Tên & Tác Chiến Tường Thành Horde Siege (9 Symbols: `2C · 2U · 3R · 1VR · 1L`)
| # | Tên Symbol | TT | Rarity | Nền | Cơ chế & Chiến thuật Horde Siege |
| :-: | :--- | :---: | :---: | :--- | :--- |
| 23 | **Thợ Sửa Tường** *(Wall Mason)* | `[MỚI]` | `C` | `+1G` | Mỗi lần xuất hiện **sửa ngay `+10% HP` cho Tường Thành** *(hoặc hồi `+15% HP` nếu kề Quặng Đá/Khu Rừng)*. |
| 24 | **Lính Canh Tháp** *(Wall Sentinel)* | `[MỚI]` | `C` | `+1G` | Cộng **`+10%` Giáp Vật Lý (`Armor`)** cho Tường Thành & Trụ gần nhất trong 5s khi quay trúng giữa Wave. |
| 25 | **Mũi Tên Đồng** *(Bronze Arrow)* | `[MỚI]` | `U` | `+0G` | Bắn ngẫu nhiên 1 trong 8 hướng: toàn bộ ô trên tia được **`×2` Vàng & Tài nguyên**. |
| 26 | **Pháo Thủ Dự Bị** *(Field Cannoneer)* | `[MỚI]` | `U` | `+2G` | Khi quay giữa lúc quái Flood đang tràn: **bắn 1 loạt pháo AoE đẩy lùi quái khỏi Tường Thành + làm choáng `1.2s`**! |
| 27 | **Mũi Tên Bạc** *(Silver Arrow)* | `[MỚI]` | `R` | `+0G` | Bắn 1 hướng: các ô trên tia được **`×3` Vàng & Tài nguyên** (+`6G` nếu xuyên `≥ 3` ô). |
| 28 | **Thuế Quan Viên** *(Tax Collector)* | `[ĐÃ CÓ]` | `R` | `+3G` | Cộng thêm **`+1G` cho mỗi Trụ đang tồn tại trên chiến trường**. |
| 29 | **Trống Trận Thành Trì** *(War Drum)* | `[MỚI]` | `R` | `+2G` | Toàn bộ Trụ & Hero tăng **`+25%` Tốc đánh** và Tường Thành nhận **`+15%` Kháng Phép & Giáp** trong `6s`! |
| 30 | **Mũi Tên Hoàng Kim** *(Golden Arrow)* | `[MỚI]` | `VR` | `+0G` | Tự chọn hướng nhiều ô nhất: các ô trên tia được **`×4` Vàng & Tài nguyên**, đồng thời tiêu diệt `Dân Làng` trên tia thành `+10G`! |
| 31 | **Kỳ Lân Thủ Thành** *(Citadel Kirin)* | `[MỚI]` | `L` | `+8G` | Dội **Mưa Sao Băng `150 TRUE DMG` toàn chiến trường** đẩy lùi đàn Flood, **sửa `+25% HP` toàn bộ Tường/Trụ**, hồi sinh Hero & buff `+2G` ô Nhân sự kề! |

### Nhóm 5 — Rương Báu, Bom & Bảo Hộ (5 Symbols: `3U · 1R · 1VR`)
| # | Tên Symbol | TT | Rarity | Nền | Cơ chế & Tác động |
| :-: | :--- | :---: | :---: | :--- | :--- |
| 32 | **Chìa Khóa Vàng** *(Golden Key)* | `[ĐÃ CÓ]` | `U` | `+1G` | Kề `Hòm Châu Báu` sẽ mở khóa & phá hủy cả 2 để nổ thưởng. |
| 33 | **Hòm Châu Báu** *(Treasure Chest)* | `[ĐÃ CÓ]` | `U` | `+1G` | Kề `Chìa Khóa` hoặc `Thợ Rèn` → vỡ thưởng **`+22G`** *(+20% tỷ lệ rơi thêm `1` Vật Liệu Đặc Biệt)*. |
| 34 | **Kẻ Trộm Đêm** *(Night Thief)* | `[MỚI]` | `U` | `-2G` | Găm quỹ **`+6G` tiền chuộc** mỗi lượt; kề `Thuế Quan` hoặc sau `3` lượt → trả cục **`+20G`**, tự rời Deck! |
| 35 | **Bồ Câu Thánh** *(Sacred Dove)* | `[MỚI]` | `R` | `+2G` | **Bảo hộ:** Ngăn phá hủy ở 8 ô kề (*Quặng/Mana/Hòm* không biến mất dù vẫn kích thưởng!), còn `Bồ Câu` tăng **`+1G` vĩnh viễn**! |
| 36 | **Bom Midas** *(Midas Bomb)* | `[MỚI]` | `VR` | `+0G` | Kề từ `3` Symbol trở lên → **phát nổ tiêu hủy toàn bộ 8 ô xung quanh**, biến mỗi ô thành **`+18G`** và **đẩy lùi bầy quái Flood**! |

### Nhóm 6 — Huyền Bí, Nhân Bản & Đa Năng (5 Symbols: `1C · 3U · 1VR`)
| # | Tên Symbol | TT | Rarity | Nền | Cơ chế & Tác động |
| :-: | :--- | :---: | :---: | :--- | :--- |
| 37 | **Học Đồ Cổ Ngữ** *(Rune Apprentice)* | `[MỚI]` | `C` | `+1 Mana` | Cộng **`+1 Mana +1G`** cho **mỗi `Học Đồ` hoặc `Pháp Sư` khác** đứng trên bàn. |
| 38 | **Pháp Sư Khoáng** *(Arcanist)* | `[ĐÃ CÓ]` | `U` | `+1 Mana` | Nhân **`×2`** sản lượng `Mạch Mana` kề 8 hướng & `+2G`. |
| 39 | **Bọc Sắc Lệnh** *(Order Capsule)* | `[MỚI]` | `U` | `+0G` | **Tự hủy sau 1 lượt Spin:** Tặng **`+1 🎲 Reroll Token` + `+1 ✂️ Removal Token` + `+4G`**. |
| 40 | **Hộp Thời Gian** *(Time Capsule)* | `[MỚI]` | `U` | `+1G` | **Tự hủy sau 1 lượt Spin:** Hồi sinh **`1` Symbol ngẫu nhiên đã bị phá hủy** trước đó vào Deck *(kể cả khi `> 20` ô)*. |
| 41 | **Lá Bài Vạn Năng** *(Wildcard)* | `[MỚI]` | `VR` | `+2G` | Sao chép sản lượng & thuộc tính của **ô giá trị cao nhất kề 8 hướng** (trợ lực mọi combo `Xưởng`, `Lò Tinh Luyện`, `Dây Chuyền`). |

### Nhóm 7 — Công Trình & Ấp Nở Quân Sự (5 Symbols: `2U · 3R`)
| # | Tên Symbol | TT | Rarity | Nền | Cơ chế & Tác động *(Không giới hạn `< 20` ô)* |
| :-: | :--- | :---: | :---: | :--- | :--- |
| 42 | **Xưởng Chế Tác** *(Workshop)* | `[ĐÃ CÓ]` | `R` | `+1 Gỗ +1 Đá` | Kề đủ `1 Rừng` + `1 Quặng Đá` → **`+10G`** & **đúc `+1 Đồng Xu Vàng` vào Deck** *(kể cả khi `> 20` ô)*. |
| 43 | **Trứng Hỏa Long** | `[ĐÃ CÓ]` | `U` | `+1G` | `⏳3` lượt nở **`Hỏa Long Tháp ★1`** vào Bench `+4G` rồi rời Deck! |
| 44 | **Tinh Thể Băng** | `[ĐÃ CÓ]` | `U` | `+1 Mana` | `⏳3` lượt kết tinh **`Băng Phong Đài ★1`** vào Bench rồi rời Deck! |
| 45 | **Khế Ước Thuế** | `[ĐÃ CÓ]` | `R` | `+2G` | `⏳3` lượt lập **`Tháp Thu Thuế ★1`** vào Bench rồi rời Deck! |
| 46 | **Lệnh Chiêu Mộ** | `[ĐÃ CÓ]` | `R` | `+1G` | `⏳2` lượt triệu hồi **`1 Hero ★1`** ngẫu nhiên vào Bench rồi rời Deck! |

---

## 5. Kho Đầy Đủ 35 Items (`8C · 9U · 10R · 5VR · 3L` — Cập Nhật Cho Horde Siege & 3 Map)

*(Giữ nguyên toàn bộ Items & Symbols qua Map 1 → Map 2 → Map 3!)*

### Nhóm 1 — Không Gian & Thao Tác Lưới (7 Items)
| # | Tên Item | TT | Rarity / Giá | Pha | Hiệu ứng chi tiết |
| :-: | :--- | :---: | :---: | :--- | :--- |
| 1 | **Xúc Xắc Bạc** | `[ĐÃ CÓ]` | `U · 25G` | Pass 0 | **Khóa (`🔒`) tối đa 2 ô** giữ nguyên vị trí trên `4×5` *(bất chấp Deck `> 20` lá)*. |
| 2 | **Nam Châm Khoáng Sản** | `[ĐÃ CÓ]` | `U · 25G` | Pass 0 | Tăng **`40%`** xác suất `Thợ Rèn / Thợ Đào Mỏ` rơi cạnh `Quặng Đá`. |
| 3 | **Con Dấu Thành Chủ** | `[ĐÃ CÓ]` | `R · 35G` | Pass 4 | 4 ô góc (`#0, #4, #15, #19`) luôn được nhân **`×2` Vàng & Tài nguyên**. |
| 4 | **Thước Đo Góc Thành** | `[MỚI]` | `R · 38G` | Pass 2 | Mọi Symbol ở **4 ô Góc tính là KỀ NHAU VỚI TOÀN BỘ 20 Ô** trên bàn! |
| 5 | **Găng Tay Đổi Chỗ** | `[MỚI]` | `R · 36G` | Chủ động | Mỗi lượt Spin được **chọn 2 ô để hoán đổi vị trí** trước khi chốt Pass 1–4! |
| 6 | **Bình Dầu Bánh Răng** | `[MỚI]` | `R · 36G` | Chủ động | Mỗi **`3` lượt Spin** được **Quay lại riêng 1 cột dọc** & cột đó **`×2G`**! |
| 7 | **Kính Thiên Văn Hoàng Gia** | `[MỚI]` | `VR · 52G` | Pass 2 | Cứ mỗi **`3 lượt Spin`**, **TẤT CẢ 20 ô trên lưới tính là kề 8 hướng với nhau**! |

### Nhóm 2 — Kinh Tế Quay, Thuế & Token (8 Items)
| # | Tên Item | TT | Rarity / Giá | Pha | Hiệu ứng chi tiết |
| :-: | :--- | :---: | :---: | :--- | :--- |
| 8 | **Bánh Răng Mạ Vàng** | `[ĐÃ CÓ]` | `C · 18G` | Quy luật | Lượt Spin **đầu mỗi Wave miễn phí (`0G`)**, các lượt sau trong Wave giảm **`-25%`** phí quay. |
| 9 | **Bảo Hiểm Ô Trống** | `[ĐÃ CÓ]` | `C · 18G` | Pass 4 | Mỗi ô **Trống** trên lưới `4×5` trả **`+1G`** *(mạnh đầu Map 1 trước khi Deck vượt 20 lá)*. |
| 10 | **Hũ Tiền Tiết Kiệm** | `[MỚI]` | `C · 18G` | Tax | Tích **`+3G`/lượt Spin** *(+`2G` nếu Skip)*; tại màn Thuế bấm **Đập Hũ** nhận **`2×` tiền tích lũy** rồi tự rời khay. |
| 11 | **Gối Nhung Thành Chủ** | `[MỚI]` | `U · 25G` | Kết Kỳ | Bấm **Đóng Tax sớm** ở lượt quay cuối khi đã đủ tiền → Draft Item sau đó **chắc chắn có ít nhất 1 Item `Rare+`**! |
| 12 | **Máy Tái Chế Sắc Lệnh** | `[MỚI]` | `U · 24G` | Draft | Cứ mỗi **`3 lần Skip`** Post-Spin Draft → tặng **`+1 🎲 Reroll Token`** hoặc **`+1 ✂️ Removal Token`**. |
| 13 | **Sổ Cái Kép** | `[ĐÃ CÓ]` | `R · 36G` | Pass 4 | Mọi lượt **Spin thứ 4** trong Wave (hoặc tổng Spin chia hết cho 4) thưởng **`+50%` Vàng (tối đa `+35G`)**! |
| 14 | **Đồng Hồ Cát May Mắn** | `[ĐÃ CÓ]` | `R · 36G` | Quy luật | Giảm hệ số tăng phí quay mỗi Wave từ `1.50×` xuống **`1.36×`**! |
| 15 | **Khế Ước Tín Dụng Hoàng Gia** | `[MỚI]` | `VR · 50G` | Tax/Shop | Ghi nợ thêm tối đa `40G` ở Shop hoặc **giảm `50%` lãi phạt Nợ** (`+20% → +10%`). |

### Nhóm 3 — Bậc Thầy Xây Deck, Rarity & Archetype (10 Items)
| # | Tên Item | TT | Rarity / Giá | Pha | Hiệu ứng chi tiết |
| :-: | :--- | :---: | :---: | :--- | :--- |
| 16 | **Cờ Thúc Giục** | `[MỚI]` | `C · 18G` | Pass 3 | Mọi Symbol đếm ngược (`Mầm Cây, Trứng Trụ, Kẻ Trộm Đêm`) **giảm `-1` lượt chờ** (tối thiểu `1`). |
| 17 | **Lò Phản Ứng Thô** | `[MỚI]` | `C · 18G` | Pass 4 | Nếu trên bàn có ít nhất `3` loại **Tài nguyên khác nhau** → cộng **`+4G` & `+1` mỗi loại (`Gỗ/Đá/Mana`)**. |
| 18 | **Lò Chuyển Hóa** | `[ĐÃ CÓ]` | `U · 25G` | Pass 4 | Mỗi Spin nếu tổng `Gỗ + Đá + Mana ≥ 10` → thưởng thêm **`+6G`**. |
| 19 | **Học Viện Công Dân** | `[MỚI]` | `U · 26G` | Pass 1 | Toàn bộ Symbol nhóm **Nhân sự** (*Tiều Phu, Đào Mỏ, Thợ Rèn, Sửa Tường, Dân Làng, Thương Gia, Thuế Quan*) cộng **`+1G` nền**. |
| 20 | **Phân Bón Cổ Thụ** | `[MỚI]` | `U · 26G` | Pass 2/3 | Cộng **`+2 Gỗ` cho `Tiều Phu`** mỗi lần chặt `Khu Rừng` hoặc thu hoạch `Rừng Cổ Thụ`, và khi `Mầm Cây` nở cạnh `Thái Dương Thạch` nâng tỷ lệ `Rừng Cổ Thụ` từ `50%` lên **`70%`**. |
| 21 | **Cỏ Bốn Lá Thành Chủ** | `[MỚI]` | `U · 28G` | Draft | Tăng **`2.5×`** trọng số Symbol **`R / VR / L`** trong Post-Spin Draft! |
| 22 | **Dây Chuyền Hàng Ngang** | `[ĐÃ CÓ]` | `R · 34G` | Pass 4 | Hàng nào có **3 ô giống hệt nhau liền kề** → thưởng **`+12G`**. |
| 23 | **Thương Hội Liên Minh** | `[ĐÃ CÓ]` | `R · 36G` | Pass 1 | Mọi `Thương Gia Chợ` & `Kho Bạc Thành` cộng **`+3G` nền**. |
| 24 | **Bầu Trời Quang Đãng** | `[MỚI]` | `R · 38G` | Pass 2 | `Thái Dương Thạch` & `Pháp Sư Khoáng` **tác động lên toàn bộ 20 ô trên bàn** không cần đứng kề! |
| 25 | **Lưỡi Kiếm Độc Tôn** | `[MỚI]` | `VR · 48G` | Pass 4 | Thưởng **`+15G` mỗi Spin**, trừ `-2G` cho mỗi loại Symbol trùng lặp `> 1` bản sao trong Deck (tối thiểu `0G`). |

### Nhóm 4 — Cầu Nối Horde Siege, Bảo Vệ Trụ/Tường & Vật Liệu Đặc Biệt (7 Items)
| # | Tên Item | TT | Rarity / Giá | Pha | Hiệu ứng chi tiết |
| :-: | :--- | :---: | :---: | :--- | :--- |
| 26 | **Bản Thảo Hoàng Gia** | `[ĐÃ CÓ]` | `U · 28G` | Pass 0 | Gấp đôi (`2×`) xác suất bốc trúng **Trứng Trụ & Lệnh Chiêu Mộ** khi Deck `> 20` ô. |
| 27 | **Khuôn Đúc & Vữa Thành** *(Siege Mold)* | `[MỚI]` | `U · 28G` | TD Build | **Giảm `-20%` chi phí Vàng & Gỗ/Đá** khi **Xây, Nâng cấp VÀ Sửa chữa Tường Thành / Trụ**! |
| 28 | **Kèn Triệu Tập** | `[ĐÃ CÓ]` | `R · 36G` | Pass 4 | Cứ mỗi **`4 lượt Spin`** toàn Run, triệu hồi thêm `1 Hero ★1` vào Bench! |
| 29 | **Kho Vũ Khí Khẩn Cấp** | `[MỚI]` | `R · 36G` | Live Spin | Kéo Spin giữa lúc bầy Flood đang tràn: **toàn bộ Trụ bắn ngay `1` loạt đạn đồng loạt** & tăng `Armor` Tường Thành `+15%` trong `3s`! |
| 30 | **Thu Hồi Phế Liệu & Tách Khoáng** *(Salvage Rig)* | `[MỚI]` | `R · 38G` | TD / Pass 2 | Khi **1 Trụ bị quái Flood phá hủy → hoàn lại `50%` Gỗ/Đá/Vàng đã đầu tư**, VÀ mỗi `5` lần đập `Quặng/Mana` đúc **`1 Vật Liệu Đặc Biệt`**! |
| 31 | **Chiến Lợi Phẩm Săn Boss** | `[MỚI]` | `VR · 50G` | Boss/Wave | Elite & Boss rơi **gấp đôi Vàng + `+1` SpecMat**; tăng giá **Bán tháo từ `50%` lên `75%`**. |
| 32 | **Dây Chuyền Lò Ấp** | `[MỚI]` | `VR · 50G` | Pass 3 | Mọi Spawner (`Mỏ Đá Sâu`, `Lều Kiểm Lâm`) khi nổ đẻ **gấp đôi (`2` lá)** & **Trứng Trụ** nở thưởng **`+8G` + giảm `-1` lượt**! |

### Nhóm 5 — Tuyệt Tác Huyền Thoại (`Legend` — 3 Items)
| # | Tên Item | TT | Rarity / Giá | Pha | Hiệu ứng chi tiết |
| :-: | :--- | :---: | :---: | :--- | :--- |
| 33 | **Dải Băng Vô Cực** *(Mobius Strip)* | `[MỚI]` | `L · 75G` | Pass 4 | Mọi khoản bị trừ (`Kẻ Trộm Đêm`, phí Spin `1G`, phạt trùng `Lưỡi Kiếm Độc Tôn`) đều **đảo dấu thành CỘNG THẲNG VÀO VÀNG (`+`)**! |
| 34 | **Vương Quyền Bất Diệt** | `[MỚI]` | `L · 80G` | Pass 4 & TD | Mọi `Trụ ★3` cộng **`+5G` mỗi Spin**; đồng thời mỗi `20G` thu từ Spin **hồi ngay `+5% HP` cho toàn bộ Tường Thành & Trụ đang hư hại**! |
| 35 | **Cỗ Máy Vĩnh Cửu Aethel** | `[MỚI]` | `L · 75G` | Toàn cục | **Nhân đôi hiệu quả mọi Tinh Chất (`Essences`)**, tặng **`+1 🎲 +1 ✂️ Token` mỗi Kỳ Thuế**, và mọi ô `permanentBonus` tăng **`×2` tốc độ** (`+2G` thay vì `+1G`)! |

---

## 6. Hệ Thống 6 Tinh Chất (`Essences` — 1 Lần Tự Hủy)

Mở khóa từ giữa Map 1 trở đi (rớt từ Mini-Boss / Boss hoặc Shop):
1. **Tinh Chất Hỏa Lò (`R`):** Sau khi phá hủy tổng cộng `4` *Quặng/Mana/Hòm* → tự vỡ, **tất cả `Thợ Rèn` nhận `+8G` vĩnh viễn + `1 Hỏa Tinh`**.
2. **Tinh Chất Ấp Rồng (`VR`):** Khi bất kỳ `Trứng Trụ / Lệnh Hero` nở → tự vỡ, **nâng miễn phí `1` Trụ/Hero `★1 → ★2`**.
3. **Tinh Chất Kho Bạc (`R`):** Nộp Tax dư `≥ 25G` → tự vỡ, thưởng **`+45G` & `+1G` vĩnh viễn cho mọi `Xu Vàng`**.
4. **Tinh Chất Kính Viễn Vọng (`VR`):** Hoạt động `4` lượt Spin rồi tự vỡ — **4 ô góc tính kề toàn bàn & `×2G`**.
5. **Tinh Chất Kiến Trúc Sư (`VR`):** Khi xây/sửa/nâng `3` công trình → tự vỡ, hoàn **`50%` chi phí gần nhất + `1 Ấn Chú Hoàng Gia`**.
6. **Tinh Chất Diệt Boss (`L`):** Khi hạ `Boss` hoặc `10` quái Khổng Lồ → tự vỡ, gọi **`1 Hero ★2` + `+35G` + hồi đầy HP toàn bộ Tường Thành**!

---

## 7. Đối Chiếu Góp Ý Đã Áp Dụng & Bảng So Sánh Phá Hủy Ô Kề (`v3.5`)

### 7.1. Bảng So Sánh Tỷ Lệ `%` Chặt / Đập Phá Hủy & Tuổi Thọ Tài Nguyên (`v2.13`)
> Toàn bộ 3 nguồn tài nguyên nền (**`Forest`**, **`Stone Quarry`**, **`Mana Vein`**) đều có **sản lượng thụ động `= 0`** khi đứng một mình; phải có **Thợ / Kích hoạt** đứng kề để khai thác và kích hoạt tỷ lệ `%` phá hủy. (Khi `Sacred Dove` đứng kề, Dove sẽ chặn phá hủy, lá tài nguyên sống tiếp mà người chơi vẫn nhận trọn mức thưởng nổ lớn + `+1G` vĩnh viễn cho Dove.)

| Thợ / Kích hoạt | Ô Tài nguyên kề (`0` thụ động) | Tỷ lệ `%` Phá hủy | Khi **KHÔNG vỡ** *(giữ nguyên lá)* | Khi **BỊ PHÁ HỦY** *(rời Deck)* | Tuổi thọ TB ($1/p$) | Hiệu ứng phụ & TB Vòng đời |
| :--- | :--- | :---: | :--- | :--- | :---: | :--- |
| **Lumberjack** (`C`, `+1G`) | **Forest** (`C`) | **`45%`** | `+3 Gỗ + 2G` | **`+5 Gỗ + 2G`** | ~2.22 lần | `25%` rơi `+1 Sapling` khi đốn hạ *(TB ~8.67 Gỗ · 4.44G)* |
| **Lumberjack** (`C`, `+1G`) | **Ancient Forest** (`VR`, `+2G`) | **`0%`** | `+5 Gỗ + 3G` | *(Không phá hủy)* | ∞ | Giữ nguyên aura `+5% MaxHP` Tường Gỗ & Trụ Cung |
| **Miner** (`C`, `+1G`) | **Stone Quarry** (`C`) | **`45%`** | `+3 Đá + 3G` | **`+5 Đá + 5G`** | ~2.22 lần | `25%` rơi `+1 Mana Vein` khi đập vỡ *(TB ~8.67 Đá · 8.67G)* |
| **Miner** (`C`, `+1G`) | **Mana Vein** (`U`) | **`35%`** | `+2 Mana + 3G` | **`+4 Mana + 6G`** | ~2.86 lần | Không rơi thêm lá *(TB ~7.71 Mana · 11.57G)* |
| **Arcanist** (`U`, `+1M`) | **Mana Vein** (`U`) | **`35%`** | `+3 Mana + 2G` | **`+6 Mana + 4G`** | ~2.86 lần | Thuần khai thác Mana *(TB ~11.57 Mana · 7.71G)* |
| **Blacksmith** (`VR`, `+2G`) | **Stone Quarry** (`C`) | **`50%`** | `+3 Đá + 3G +1G perm` | **`+5 Đá + 5G +1G perm`** | 2.00 lần | +5% Tower DMG *(TB ~8.00 Đá · 8.00G · +2G perm)* |
| **Blacksmith** (`VR`, `+2G`) | **Mana Vein** (`U`) | **`50%`** | `+3 Mana + 4G +1G perm` | **`+5 Mana + 6G +2G perm`** | 2.00 lần | +5% Tower DMG *(TB ~8.00 Mana · 10.00G · +3G perm)* |

| Nội dung anh góp ý | Đã cập nhật ở `v3.5` |
| :--- | :--- |
| `Sửa Tường / Trụ`: *có thời gian sửa, vẫn chịu dame & có thể vỡ; dự kiến 3V + 3 Gỗ sửa 30%* | Đã chốt **Repair-Over-Time (`3G + 3 Gỗ` sửa `30% Max HP` trong `5s`)**, vẫn nhận sát thương bình thường (`Net = Repair - DPS`). |
| `Mầm Cây → Rừng Cổ Thụ`: *bình thường ra Khu Rừng, kề Thái Dương Thạch 50/50* | Đã sửa **bình thường `100%` ra `Khu Rừng`**, **chỉ kề `Thái Dương Thạch` mới có tỷ lệ `50/50` ra `Rừng Cổ Thụ` (`VR`)**. |
| `Nam Châm Khoáng Sản`: *tăng 40% thôi nhé* | Đã hạ từ `70%` xuống **`40%`**. |
| `Lều Kiểm Lâm` (`R`) · `Rừng Cổ Thụ` (`VR`) · `Thợ Rèn` (`VR`) | Đã cập nhật đúng 3 bậc Rarity & rút `Thợ Rèn` khỏi Starter Deck. |
| `Mỏ Đá Sâu` (*random*) & `Deck > 20` (*random vẫn thêm vào*) | Đã đổi sang `40%/8%` random mỗi lượt & bỏ hoàn toàn giới hạn `< 20` ô. |
| **Cấu trúc:** `3 Map × 20–30 màn · Flood Horde · Tường/Trụ có HP · Giữ Items/Symbols qua Map` | Đã tích hợp đầy đủ vào **Master GDD** & **Local Handoff**. |
| `Lumberjack / Miner / Arcanist / Blacksmith` (`v2.13`): *Đồng bộ `0` thụ động cả 3 tài nguyên & tỷ lệ `%` phá hủy ô kề* | Đã đặt **`Forest` = `0 Gỗ`**, **`Stone Quarry` = `0 Đá`**, **`Mana Vein` = `0 Mana`** thụ động; áp dụng tỷ lệ phá hủy **`45% / 35% / 50%`** cùng bảng so sánh chi tiết tại Mục `7.1`. |

| **Vai trò Hero trong chế độ Flood** | Đã chốt **Phương án A: Hero Đóng Đồn Trên Tường — 100% Tự Động** (`Smart Auto-Cast`, không điều khiển tay). |
| **Quay Không Giới Hạn & Mốc `8/16/32/64+` (`v2.22`)** | Bỏ giới hạn lượt cố định; áp dụng phí quay lũy tiến theo Wave `round(base × 1.45^k) + 2k` (`base = 4/7/11/16/22G`) kèm 2 lần roll Relic (`35%→85%` + Pity `+20%`) & Loot (`60%→100%`) tại các mốc `8, 16, 32, 64+` và cập nhật 3 Relic (`Golden Gear`, `Lucky Hourglass`, `Double Ledger`). |

### Bước Tiếp Theo:
Anh duyệt xong bản thiết kế Chiến đấu mới tại [Concept_B_Combat_Walls_Heroes_And_Counters_Design.md](file:///d:/workspace/PERSONAL/antigraivity/landlord/docs/Concept_B_Combat_Walls_Heroes_And_Counters_Design.md) là mình bắt đầu triển khai **Code Chặng 1** luôn ạ!
