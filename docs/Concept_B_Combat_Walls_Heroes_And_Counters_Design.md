# SPIN OF THE CITY LORD — Thiết Kế Tường Thành, Công Sự, Hero Tự Động & Ma Trận Khắc Hệ (v1.5)

> **Trạng thái:** **ĐÃ DUYỆT TOÀN BỘ THIẾT KẾ (`v1.5`)** *(Đã khóa **Auto-Hero Cơ Động Tự Do Toàn Thành (`4/4` slot, phạm vi `4.4` ô, không còn đứng trên đỉnh Tường)**, **Bẫy Lưới Trời `Sky Net Trap` + Làm chậm bay trên Tường + Phòng không Thành Chủ**, **Đội Lính phòng thủ quanh nhà `1.15–1.20` ô tăng quân `+1`/Wave tới `Max 5` & XP `★1→★3`**, **Đội Cứu Thương Di Động dùng Mana (`1.20` ô)**, **Builder Ưu Tiên Xây Trước Sửa + Auto-Repair**, **Bộ Sprite 2.5D Volumetric (`units_25d/`)**, và **UX/UI `v6`**)*  
> **Liên kết đồng bộ:** [UX/UI v6 Interactive Mockup](file:///d:/workspace/PERSONAL/antigraivity/landlord/mockups/city_lord_ui_v6.html) · [Concept_B_Slot_Symbols_And_Items_Design.md](file:///d:/workspace/PERSONAL/antigraivity/landlord/docs/Concept_B_Slot_Symbols_And_Items_Design.md) (`v3.5`) · [Concept_B_CityLord_GDD.md](file:///d:/workspace/PERSONAL/antigraivity/landlord/docs/Concept_B_CityLord_GDD.md) (`v2.19`) · [LOCAL_HANDOFF.md](file:///d:/workspace/PERSONAL/antigraivity/landlord/LOCAL_HANDOFF.md)

---

## 1. Tổng Quan Chiến Trường Horde Flood Siege & Phòng Tuyến 3 Lớp

Khác với Thủ thành đường mòn cũ, toàn bộ chiến trường của **3 Map × 20–30 màn** (`1 Wave = 1 Màn`) vận hành theo mô hình **Mặt Trận Mở — Phòng Tuyến 3 Lớp**:

```
   [RÌA BẢN ĐỒ: QUÁI FLOOD TRÀN ĐA HƯỚNG]
                     │  │  │  (Không đường mòn cố định;
                     ▼  ▼  ▼   nhiều cánh tràn tổng lực)
 ┌────────────────────────────────────────────────────────┐
 │ LỚP 1 — TIỀN TUYẾN (Ngoài Tường)                       │
 │  • Rào Chông Gai, Hào Dầu Lửa, Bẫy Băng/Độc            │
 │  • Ô Đất Tiền Tiêu (đặt Trụ tiền tiêu / Doanh Trại)    │
 └─────────────────────────┬──────────────────────────────┘
                           ▼ (Nếu Lớp 1 sập hoặc bị lướt qua)
 ┌────────────────────────────────────────────────────────┐
 │ LỚP 2 — TUYẾN TƯỜNG THÀNH & ĐỘI HERO CƠ ĐỘNG TOÀN THÀNH   │
 │  • 4 Mặt Tường Thành (HP, Giáp, Kháng Phép)            │
 │  • Tối đa 4 HERO TỰ ĐỘNG tuần tra khắp Thành Chủ 360°  │
 └─────────────────────────┬──────────────────────────────┘
                           ▼ (Nếu 1 đoạn Tường VỠ → Mở lỗ hổng!)
 ┌────────────────────────────────────────────────────────┐
 │ LỚP 3 — NỘI THÀNH & CỔNG THÀNH TRÌ (`City HP = 20`)    │
 │  • Trụ Chủ Lực Tầm Xa (Cung / Phép / Pháo / Thu Thuế)  │
 │  • Đài Kỹ Công Sửa Chữa & Chòi Pháo Sáng Khắc Hệ       │
 └────────────────────────────────────────────────────────┘
```

### Quy Luật Vận Hành Của 3 Map (Đề Xuất 25 Màn / Map = 75 Màn)
| Map | Số Màn & Kỳ Thuế | Hướng Quái Flood & Số Đoạn Tường | Đặc Điểm Địa Hình & Môi Trường |
| :--- | :---: | :---: | :--- |
| **Map 1: Biên Thùy Rừng Thông** | `25 màn` (`5` Kỳ Thuế · Boss M25) | **1 Mặt trận rộng (Hướng Tây)** · `3` phân đoạn Tường · `3` chốt Hero | Địa hình trung tính, tập trung làm quen nhịp `Flood → Sửa Tường → Quay 4×5`. |
| **Map 2: Thung Lũng Tro Tàn** | `25 màn` (`5` Kỳ Thuế · Boss M50) | **2 Mặt trận (Tây + Bắc)** · `4` phân đoạn Tường · `4` chốt Hero | Nền tro nóng tăng **`+15% 🔥 Sát thương Hỏa`**, thỉnh thoảng có đợt quái cảm tử bom lửa. |
| **Map 3: Hắc Thành Hoàng Gia** | `25 màn` (`5` Kỳ Thuế · Final Boss M75) | **3 Hướng bao vây (Tây + Bắc + Nam)** · `5` phân đoạn Tường · `4` chốt Hero | Sương mù Hắc Ám tăng **`+15%` hồi máu quái** (cần Ngọc/Hero Ánh Sáng & Pháo Sáng khắc chế!). |

- **Đồng hồ màn (`1 Wave = 1 Màn`):** Mỗi màn có **Pha Chuẩn Bị (Cooldown quay 4×5 / xây / sửa không giới hạn thời gian hoặc bấm `▶ Gọi Wave`)** → **Pha Chiến Đấu (`25–45 giây` tùy đợt Flood)**.
- **Luật Tràn Lỗ Hổng:** Khi một phân đoạn Tường Lớp 2 tụt về `0 HP`, đoạn tường đó bị **Phá Hủy (Breached)** — bầy Flood cánh đó lập tức tràn qua lỗ hổng đánh thẳng vào Trụ Lớp 3 và trừ `City HP` tại Thành Trì Chính!

---

## 2. Thiết Kế Tường Thành & 5 Công Sự Phụ Trợ (`Walls & Fortifications`)

Mọi Tường Thành, Trụ và Công Sự đều là **đơn vị tiêu hao có thanh HP**, **chịu sát thương từ quái Flood**, và dùng cơ chế **Repair-Over-Time** dưới hỏa lực:

### 2.1. Tường Thành Phân Đoạn (3 Cấp Nâng Cấp Cho Từng Đoạn)
| Cấp Tường | HP / Giáp / Kháng Phép | Chi phí Dựng Lại / Nâng Cấp | Đặc điểm chiến thuật |
| :--- | :---: | :--- | :--- |
| **`★1` Tường Gỗ Gia Cố** *(Cơ bản đầu Map)* | `450 HP · 20 Armor · 10 MagicRes` | Xây lại đoạn vỡ: `4 Gỗ + 6G` | Nhẹ, rẻ, dễ dựng lại ngay nếu bị vỡ cánh phụ; yếu trước quái *Bom Lửa* (`×1.5` DMG nhận). |
| **`★2` Tường Đá Thành Cổ** | `950 HP · 50 Armor · 25 MagicRes` | Nâng `★1 → ★2`: `6 Đá + 12G`<br>Xây lại mới `★2`: `8 Đá + 16G` | Kháng tốt *Goblin, Bộ Binh, Bom Lửa*; chịu được sức ép **Xe Phá Thành** lâu gấp đôi. |
| **`★3` Tường Thép Cổ Ngữ** | `1800 HP · 85 Armor · 55 MagicRes` | Nâng `★2 → ★3`: `10 Đá + 4 Mana + 24G + 1 Thép Thánh Quang` | **Nội tại Đỉnh:** Phản **`15%` sát thương cận chiến** lên quái đang cắn tường & giảm `-30%` sát thương cháy DoT! |

### 2.2. Luật Sửa Chữa Dưới Hỏa Lực & Khóa Sửa Lỗ Hổng (`Repair-Over-Time` & `Breach Repair Lock`)
- **Với đoạn Tường / Trụ còn nguyên (`HP > 0`):** Tốn **`3 Vàng + 3 Gỗ`** *(Tường Gỗ / Trụ nhẹ)* hoặc **`3 Vàng + 3 Đá`** *(Tường Đá-Thép / Trụ nặng)* để sửa **`30% Max HP` trong `5 giây`** (`+6% Max HP / giây`).
  - **Chịu sát thương bình thường trong lúc sửa:** $\text{Net HP/s} = \text{RepairRate} - \text{Incoming DPS}$. Khi đang bị đàn Flood đánh rát, lượng hồi thực tế sẽ ít hơn `30%`, và nếu `Incoming DPS > RepairRate` công trình vẫn tụt máu hoặc vỡ ngay trong lúc đang sửa!
- **Với đoạn Tường đã bị phá hủy (`HP = 0 · BREACH!`):**
  - **KHÓA SỬA CHỮA (`Breach Repair Lock`):** Không thể sửa chữa hay dựng lại đoạn Tường bị vỡ **khi vẫn còn bất kỳ quái địch nào đứng trong vùng lỗ hổng (`Breach Zone`)**.
  - **Điều kiện mở khóa:** Hero nhảy xuống cận chiến cùng Trụ Lớp 3 phải **đẩy lùi hoặc tiêu diệt sạch quái ra khỏi vùng lỗ hổng**, lúc đó mới bấm dựng lại / sửa đoạn Tường được (và khi tường hồi phục hoàn tất, Hero tự leo lên lại đỉnh tường!).

### 2.3. 5 Loại Công Sự Phụ Trợ (`Fortifications` — Có HP / Lượt Kích Tiêu Hao)
Người chơi đặt tự do vào các ô **Lớp 1 (ngoài Tường)** hoặc ô **Hỗ trợ Lớp 3 (sau Tường)** bằng Gỗ/Đá/Mana/Vàng từ máy quay `4×5`:

| # | Tên Công Sự | Vị trí | Độ bền / HP | Chi phí | Cơ chế tác động lên bầy Flood |
| :-: | :--- | :---: | :---: | :--- | :--- |
| 1 | **Rào Chông Gai Thép** *(Spiked Barricade)* | Lớp 1 *(Tiền tuyến)* | `320 HP · 30 Armor` | `3 Gỗ + 2 Đá + 5G` | Ép quái Flood đứng lại phá rào trước khi tới Tường; làm chậm `-30%` & phản **`18 PHYS DMG`** mỗi đòn quái cắn vào! |
| 2 | **Hào Dầu Lửa** *(Blazing Oil Trench)* | Lớp 1 *(Mặt đất)* | Bền **`3` màn** *(tiêu hao)* | `2 Gỗ + 2 Mana + 6G` | Không bị đánh vỡ bởi cận chiến; bốc cháy đốt **`14 FIRE DMG/s` AoE** toàn bộ bầy Flood đi ngang *(cộng hưởng cực mạnh với Rào Chông giữ chân quái)*! |
| 3 | **Bẫy Băng / Độc Công Thành** *(Siege Trap)* | Lớp 1 *(Mặt đất)* | **`3` lần kích nổ** rồi mất | `2 Đá + 2 Mana + 6G` | Kích nổ khi `≥ 3` quái giẫm lên: nổ AoE `75px` **đóng băng `1.5s`** *(Bẫy Băng)* hoặc **trừ `-35% Armor` trong `5s`** *(Bẫy Độc)*. |
| 3b | **Bẫy Lưới Trời** *(Sky Net Trap)* | Lớp 1 *(Tiền tuyến)* | **`4` lượt bắn** rồi mất | `3 Gỗ + 5G` | Tự động phóng lưới bola vào Quái Bay trong `60px`, **kéo xuống đất `3.5s` (`-60%` tốc độ)** để Bộ Binh & Pháo Đá cùng đánh được! |
| 4 | **Đài Kỹ Công Sửa Chữa** *(Field Repair Post)* | Lớp 3 *(Nội thành)* | `260 HP · 15 Armor` | `4 Gỗ + 4 Đá + 12G` | Tự động bắn tia sửa chậm **`+1.5% MaxHP/s`** liên tục trong màn cho **`2` đoạn Tường / Trụ kề bên** mà không tốn thêm tài nguyên! |
| 5 | **Chòi Pháo Sáng Khắc Hệ** *(Counter Beacon)* | Lớp 3 *(Nội thành)* | `240 HP · 15 Armor` | `2 Đá + 4 Mana + 10G` | Tỏa hào quang bán kính `150px`: tăng **`+15%` sát thương Khắc Hệ** cho mọi Trụ/Hero trong vùng & giảm **`50%` khả năng hồi máu** của *Pháp Sư Hắc Ám*! |

---

## 3. Hệ Thống 6 Auto-Heroes Đóng Đồn Trên Tường (`Phương Án A — 100% Tự Động`)

### 3.1. Nguyên Tắc 2 Trạng Thái Của Auto-Hero (`Trên Tường` vs. `Thành Vỡ Cận Chiến`)
1. **Không điều khiển tay trong trận (`100% Auto-Action`):** Người chơi bố trí Hero từ Bench vào các **Chốt Hero trên Tường Lớp 2** (tối đa `3` chốt ở Map 1, `4` chốt ở Map 2–3), Merge `★1→★3` và khảm Ngọc; mọi hành động chiến đấu trong Wave đều hoàn toàn tự động.
2. **Trạng thái 1 — Đóng Đồn Trên Tường (`WALL INTACT` — Phân hóa rõ `Melee` vs. `Ranged`):**
   - **Hero Tầm Xa (`Ranged` — *Lyra, Sol, Bram, Seraphina*):** Đứng trên đỉnh Tường bắn/phóng phép tự động xuống cả **quái mặt đất lẫn quái Bay**, đồng thời phát Hào Quang & Smart Auto-Cast Skill.
   - **Hero Cận Chiến (`Melee` — *Lord Vanguard, Gilded Rogue*):** Khi Tường còn nguyên, **KHÔNG thể đánh xuống quái mặt đất bên dưới** — họ chỉ phát **Passive / Hào Quang (Aura)** gia cố Tường & buff Trụ kề, kích hoạt Skill hỗ trợ đồng minh, **VÀ trực tiếp chém chặn Quái Bay (`Flying`)** lướt ngang đỉnh tường!
3. **Trạng thái 2 — Thành Vỡ & Nhảy Xuống Cận Chiến (`BREACH COMBAT`):**
   - Ngay khi phân đoạn Tường nơi Hero đứng vỡ (`0 HP`), **Hero lập tức tự nhảy xuống đứng ngay tại vùng lỗ hổng (`Breach Zone`)** để giao chiến trực tiếp chặn bầy Flood tràn vào trong!
   - **Lợi thế vượt trội của Hero Cận Chiến (`Melee`) khi Thành Vỡ:**
     - Sở hữu **HP cao, Giáp dày, Chặn Đàn (`Block 3–5` quái), Chém Lan (`Cleave AoE`) và Đẩy Lùi (`Knockback`)** cực mạnh — giúp đẩy sạch bầy Flood ra khỏi lỗ hổng để **mở khóa thi công dựng lại Tường**!
   - **Bất lợi của Hero Tầm Xa (`Ranged`) khi Thành Vỡ:** Chỉ lùi về rìa sau lỗ hổng bắn cầm cự (`Block = 0`, máu/giáp mỏng, dễ bị đàn Flood lướt qua).
4. **Ngất & Tái Triển Khai:** Hero chỉ rơi vào trạng thái **Ngất (`12s` · `9s` ở `★3`)** khi tự họ tụt về `0 HP` trong lúc cận chiến hoặc trúng kỹ năng Boss; sau khi hồi sinh tự quay lại chốt Tường còn nguyên hoặc hỗ trợ lỗ hổng gần nhất.

### 3.2. Bảng Thiết Kế Chi Tiết 6 Auto-Heroes (`1U · 3R · 1VR · 1L`)
| # | Hero & Phẩm Cấp | Loại · Hệ & Vai Trò | Trạng thái 1: **Trên Tường** *(Aura + Đánh Bay)* | Trạng thái 2: **Thành Vỡ (Cận Chiến)** & Auto-Skill (`★3`) |
| :-: | :--- | :---: | :--- | :--- |
| 1 | **Kỵ Sĩ Thành Chủ** *(Lord Vanguard)* · **`U`** | **`[Melee]`** · `✨ Ánh Sáng / ⚔️ Vật Lý` · **Chống Đột Kích & Đẩy Lùi** | Không đánh quái đất; chém **Quái Bay (`22 ATK`)**; Skill `SHIELD WALL!` chỉ buff **`+180 Shield`** cho Tường & đánh bay trong `1.2` ô. **Aura:** `+25% Armor` & `-15%` dame tường. | **Nhảy xuống Breach (`420 HP · 45 Armor · Block 4`):** Chém lan AoE; **Skill `SHIELD CHARGE!` (`CD 12s`)** dội sóng đẩy lùi mượt bầy Flood **`0.85` ô** (`0.25s`, phạm vi `1.2` ô) ra khỏi lỗ hổng + choáng `1.8s`!<br>**`★3`:** Phản `50%` sát thương cận chiến & mở khóa sửa Tường cực nhanh. |
| 2 | **Cung Thần Lyra** *(Ranger)* · **`R`** | **`[Ranged]`** · `⚔️ Vật Lý / ⚡ Sét` · **Bắn Xa & Diệt Bay** | Bắn cả mặt đất & Bay (`26 ATK · 1.45/s · 210px`). **Aura (`140px`):** `+15% ASPD` & `+10% Range` cho Trụ kề. | Lùi sau lỗ hổng bắn tiếp (`160 HP · 12 Armor · Block 0`). **Skill Bão Tên Xuyên Phá (`CD 10s`)** mưa `16` mũi tên AoE (`×1.4 DMG` lên Flying & Pháp Sư).<br>**`★3`:** Mọi đòn thường xuyên thẳng qua `2` mục tiêu. |
| 3 | **Pháp Sư Sol** *(Archmage)* · **`R`** | **`[Ranged]`** · `🔥 Hỏa / ❄️ Băng` · **AoE & Khống Chế** | Bắn phép từ trên Tường (`30 MAGIC · 1.0/s · 185px`). **Aura (`140px`):** `+20% Magic DMG` cho Trụ kề. | Lùi sau lỗ hổng hỗ trợ (`145 HP · 10 Armor · Block 0`). **Skill Thiên Thạch Song Nguyên (`CD 13s`)** nổ AoE `115px` + **đóng băng `2.0s`** + cháy `3s`.<br>**`★3`:** Đòn thường tự gắn ngẫu nhiên `FIRE` hoặc `ICE`. |
| 4 | **Thương Nhân Chiến Binh** *(Gilded Rogue)* · **`R`** | **`[Melee]`** · `☠️ Độc / ⚔️ Vật Lý` · **Chặn Đàn Farm Vàng** | Không đánh quái đất; chém **Quái Bay** lướt qua tường (`28 ATK`). **Aura (`160px`):** **`+25%` Vàng rơi** từ mọi quái chết trong tầm! | **Nhảy xuống Breach (`290 HP · 28 Armor · Block 2`):** Chém cực nhanh (`1.6/s`) đánh **Độc trừ Armor** & né `25%` đòn; **Skill Mưa Dao Đoạt Bảo (`CD 11s`)** kết liễu mục tiêu quanh lỗ hổng rơi **`+5G`/mạng**!<br>**`★3`:** `+10G`/mạng, đẩy lùi nhẹ kẻ trúng chí mạng & mỗi crit rơi `+1G`. |
| 5 | **Đại Công Tước Bram** *(Siege Master)* · **`VR`** *(MỚI)* | **`[Ranged]`** · `🔥 Hỏa / ⚔️ Vật Lý` · **Pháo Kích & Sửa Tường** | Bắn súng cối từ trên Tường (`34 ATK · 0.85/s · 195px`). **Aura:** Hồi **`+1.5% HP/s`** cho Tường & `+25%` tốc sửa. | Lùi sau lỗ hổng bắn yểm trợ (`210 HP · 22 Armor · Block 0`). **Skill Loạt Đạn Cối (`CD 14s`)** dội `5` quả cối AoE đẩy lùi **Xe Phá Thành** + trừ `-35% Armor` `5s`.<br>**`★3`:** Tung Skill hồi tức thì `+10% HP` đoạn Tường. |
| 6 | **Thánh Nữ Seraphina** *(Dawn Seraph)* · **`L`** *(MỚI)* | **`[Ranged]`** · `✨ Ánh Sáng` · **Cứu Tuyến & Diệt Hắc Ám** | Bắn tia Thánh Quang (`40 TRUE/MAGIC · 1.1/s · 220px`). **Aura Toàn Mặt Trận:** `+20%` sát thương Khắc Hệ & kháng chậm Boss. | Lùi sau lỗ hổng giữ tuyến (`185 HP · 18 Armor · Block 0`). **Skill Thánh Quang Phán Quyết (`CD 16s`)** quét `TRUE DMG` + khóa hồi máu + hồi `+15% HP` mọi Tường/Trụ.<br>**`★3`:** Bất tử `3s` cho 1 đoạn Tường sắp vỡ (`1` lần/màn). |

---

## 4. Bảng Chỉ Số 9 Trụ Phòng Thủ (Tiêu Hao Có HP + Khắc Hệ)

- Mọi Trụ trên sân đều có **`HP / Armor / MagicRes`** riêng, có thể bị quái Flood công phá và sửa bằng **Repair-Over-Time (`3G + 3 Gỗ/Đá`)**.
- **Hệ số nâng sao:** `★2` = **`1.75×` ATK & HP** (mở ô Ngọc thứ 2) · `★3` = **`2.80×` ATK & HP** (mở Nội tại Đỉnh).

### 4.1. 4 Trụ Cơ Bản (Xây & Nâng Bằng `Vàng + Gỗ/Đá/Mana + 1 SpecMat ở ★3`)
| Trụ Cơ Bản | Hệ & Loại DMG | `★1` HP / Giáp / K.Phép | `★1` ATK · ASPD · Tầm | Chi phí Xây (`★1`) & Nâng (`★2` / `★3`) | Vị trí & Nội tại `★3` |
| :--- | :---: | :---: | :--- | :--- | :--- |
| **1. Tháp Cung Thủ** | `⚔️ PHYS` *(Bắn Bay)* | `220 HP · 15A · 10M` | `18 ATK · 1.3/s · 190px` | `★1: 4 Gỗ + 6G`<br>`★2: 6 Gỗ + 2 Đá + 12G`<br>`★3: 10 Gỗ + 4 Đá + 24G + 1 Tinh Thể Sét` | Đặt **Lớp 3** diệt Bay/Pháp Sư.<br>**`★3`:** Mỗi phát thứ `4` bắn `2` mũi tên. |
| **2. Pháo Đá** | `🔥/⚔️ PHYS` *(AoE 65px)* | `280 HP · 25A · 10M` | `32 ATK · 0.58/s · 175px` | `★1: 3 Gỗ + 4 Đá + 8G`<br>`★2: 4 Gỗ + 6 Đá + 14G`<br>`★3: 6 Gỗ + 10 Đá + 26G + 1 Hỏa Tinh` | Đặt **Lớp 3** dọn bầy Flood.<br>**`★3`:** Đạn nổ choáng `0.45s` quái thường. |
| **3. Tháp Phép** | `✨ MAGIC` *(Bắn Bay)* | `210 HP · 10A · 30M` | `24 ATK · 0.90/s · 180px` | `★1: 2 Đá + 4 Mana + 8G`<br>`★2: 3 Đá + 6 Mana + 14G`<br>`★3: 5 Đá + 10 Mana + 26G + 1 Lõi Băng` | Đặt **Lớp 3** trị Giáp Sắt.<br>**`★3`:** Mỗi phát trừ `-15% MagicRes` cộng dồn. |
| **4. Doanh Trại Tiền Tiêu** | `⚔️ PHYS` *(Chặn Đàn)* | `420 HP · 35A · 15M` | Sinh **`2` Lính** (`140 HP · 12 ATK · hồi 8s`) | `★1: 3 Gỗ + 3 Đá + 8G`<br>`★2: 5 Gỗ + 5 Đá + 14G`<br>`★3: 8 Gỗ + 8 Đá + 26G + 1 Thép Thánh` | Đặt **Lớp 1** làm lá chắn sống trước Tường.<br>**`★3`:** `3` Hiệp Sĩ phản `20%` sát thương! |

### 4.2. 5 Trụ Nâng Cao (`Auto-Merge` Miễn Phí **HOẶC** Chế Tạo/Nâng Bằng `Vàng + Mat + SpecMat`)
| Trụ Nâng Cao | Hệ Mặc Định | `★1` HP / Giáp / K.Phép | `★1` ATK · ASPD · Tầm | Nội tại `★3` & Vai trò chống Flood |
| :--- | :---: | :---: | :--- | :--- |
| **1. Hỏa Long Tháp** *(Hỏa Tinh)* | `🔥 FIRE (MAGIC AoE)` | `260 HP · 20A · 25M` | `28 ATK · 0.85/s · 180px` | Vũng cháy `3s` (`12 DMG/s`). **`★3`:** Mỗi `7s` khạc luồng lửa quét thẳng cả mặt trận! |
| **2. Băng Phong Đài** *(Lõi Băng)* | `❄️ ICE (MAGIC AoE)` | `300 HP · 25A · 25M` | `16 ATK · 0.95/s · 165px` | Làm chậm `-35%` diện rộng + `20%` đóng băng `1s`. **`★3`:** Quái đóng băng nhận **`+35%` mọi sát thương**! |
| **3. Lôi Đài Thiên Phạt** *(Tinh Thể Sét)* | `⚡ LIGHTNING (Chain)` | `240 HP · 15A · 30M` | `28 ATK · 1.0/s · 195px` | Sét nảy `4` mục tiêu (`+15% DMG`/lần nảy, cực mạnh trị Quái Bay). **`★3`:** Nảy `6` mục tiêu & giật choáng `0.8s`! |
| **4. Tháp Thu Thuế** *(Ấn Chú Hoàng Gia)* | `✨ LIGHT / PHYS` | `240 HP · 20A · 20M` | `22 ATK · 1.45/s · 200px` | Quái chết trong tầm rơi **`+50% Vàng`** (`★2`: `+75%`, `★3`: `+100%` + mỗi 10 phát bắn thưởng `+1G`!). |
| **5. Đài Vệ Binh Hoàng Gia** *(Thép Thánh)* | `✨ LIGHT / PHYS` *(Chặn)* | `480 HP · 45A · 30M` | Sinh **`2` Vệ Binh** (`210 HP · 18 ATK`) | Đặt **Lớp 1 hoặc kề Tường**: hồi `+2% HP/s` cho đoạn Tường gần nhất & buff `+15% ASPD` Trụ kề khi Vệ Binh đỡ đòn (`★3`)! |

---

## 5. Công Thức Chiến Đấu, Ma Trận Khắc Hệ & 6 Phản Ứng Nguyên Tố

### 5.1. Công Thức Đối Xứng (Trụ/Hero ↔ Quái Flood)
$$\text{FinalDMG} = \text{RawDMG} \times \frac{100}{100 + \text{Defense}} \times \text{ElementCounterMult} \times \text{CritMult}$$
- Nếu đòn đánh hệ `PHYS`: `Defense = Armor` · Nếu hệ `MAGIC`: `Defense = MagicRes` · Nếu `TRUE`: bỏ qua giáp (`Defense = 0`).
- **Ngọc Thuộc Tính gắn vào Trụ/Hero:** Trụ/Hero `★1` lắp `1` Ngọc (đổi/bổ sung Hệ cho đòn đánh); từ `★2` lắp `2` Ngọc khác loại để kích hoạt **6 Phản Ứng Nguyên Tố** (`Cooldown 1.5s / mục tiêu`).

### 5.2. Ma Trận Khắc Hệ (`×1.50` Khắc Chế Mạnh · `×1.00` Trung Tính · `×0.70` Bị Kháng)

| Hệ Tấn Công | Goblin / Bầy Đông | Giáp Sắt / Cơ Giới | Quái Bay (`Flying`) | Xe Phá Thành / Boss | Pháp Sư Hắc Ám | Quái Hỏa / Rồng | Golem Băng |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **🔥 Hỏa (`FIRE`)** | **`×1.50`** *(Cháy lan)* | `×1.00` | `×1.00` | `×1.00` | `×1.00` | **`×0.70`** *(Kháng)* | **`×1.50`** *(Tan chảy)* |
| **❄️ Băng (`ICE`)** | `×1.00` | `×1.00` | `×1.00` | **`×1.50`** *(Giảm tốc)* | `×1.00` | **`×1.50`** *(Dập lửa)* | **`×0.70`** *(Kháng)* |
| **⚡ Sét (`LIGHTNING`)** | `×1.00` | **`×1.50`** *(Xuyên giáp)* | **`×1.50`** *(Rụng cánh)* | `×1.00` | **`×0.70`** *(K.Phép)* | `×1.00` | `×1.00` |
| **☠️ Độc (`POISON`)** | **`×0.70`** *(Chưa kịp thấm)* | **`×1.50`** *(Ăn mòn giáp)* | `×1.00` | **`×1.50`** *(% MaxHP)* | `×1.00` | `×1.00` | `×1.00` |
| **✨ Ánh Sáng (`LIGHT`)** | `×1.00` | `×1.00` | `×1.00` | `×1.00` | **`×1.50`** *(Khóa hồi máu)* | `×1.00` | `×1.00` |
| **⚔️ Vật Lý (`PHYS`)** | `×1.00` | **`×0.70`** *(Bị cản giáp)* | `×1.00` *(Nếu bắn bay)* | **`×0.70`** *(Da dày)* | **`×1.50`** *(Diệt Pháp Sư)* | `×1.00` | `×1.00` |

### 5.3. 6 Phản Ứng Nguyên Tố Cho Đám Đông Flood (`CD 1.5s` / Mục Tiêu)
1. **🔥 + ❄️ Sốc Nhiệt (`Melt`):** Nổ tức thì **`×1.50` sát thương đòn đánh**, rất hiệu quả dứt điểm Elite & Boss.
2. **❄️ + ⚡ Siêu Dẫn (`Superconduct`):** Sóng AoE `80px` trừ **`-40% Armor`** & làm chậm `-25%` trong `3s` — mở khóa sát thương cho Tháp Cung & Pháo!
3. **🔥 + ☠️ Khí Nổ (`Combustion`):** Kích nổ độc thành vòng lửa AoE `85px` (`120% ATK`) & lây nhiễm Độc sang `4` quái Flood xung quanh!
4. **⚡ + ☠️ Ăn Mòn Chuỗi (`Corrosive Arc`):** Sét nảy `4` mục tiêu mang theo hiệu ứng trừ `-30% Armor` lan truyền trên cả đàn.
5. **✨ + 🔥 Thánh Hỏa (`Solar Flare`):** Đòn chí mạng gây thêm `+45% ATK` **`TRUE DMG`** & làm mù (`-30%` sát thương quái đánh vào Tường/Rào trong `3s`)!
6. **✨ + ❄️ Giam Cầm Pha Lê (`Prism Freeze`):** Đóng băng cứng **`1.5s`** mục tiêu & nổ vùng nhỏ `50px`; quái chết khi đóng băng rơi thêm **`+3 Gold`**!

---

## 6. Hệ Thống 10 Quái Vật Flood & 3 Map Bosses

| # | Quái Vật Flood | Xuất hiện | Hệ & Chỉ số cơ bản | Vàng rơi | Hành vi AI trên Mặt Trận Mở & Điểm yếu Khắc Hệ |
| :-: | :--- | :---: | :--- | :---: | :--- |
| 1 | **Goblin Bầy Đông** | Map 1 M1+ | `Bầy Đông` · Máu thấp · Cực nhanh · `ATK 6` | `+1G` | Tràn theo đàn đông `15–40` con cắn Rào/Tường. **Sợ:** `🔥 Hỏa / Pháo Đá`. |
| 2 | **Bộ Binh Phản Loạn** | Map 1 M1+ | `Cân Bằng` · Máu vừa · `20 Armor` · `ATK 12` | `+2G` | Đội hình bộ binh chuẩn công phá Lớp 1 & Lớp 2. **Khắc chế dễ bằng mọi Trụ.** |
| 3 | **Cảm Tử Bom Lửa** | Map 1 M8+ | `🔥 Hỏa` · Nhanh · `ATK Nổ 95` vào công trình | `+3G` | Lao thẳng tới Rào/Tường gần nhất và **tự kích nổ AoE** gây sát thương cực lớn lên Tường Gỗ! **Sợ:** `❄️ Băng / Cung`. |
| 4 | **Kỵ Sĩ Dơi** *(Flying)* | Map 1 M6+ | `Bay` · Nhanh · `0 Armor` · `ATK 10` | `+3G` | **Bay vượt qua Lớp 1 & Lớp 2**, nhắm thẳng Trụ Lớp 3 hoặc Cổng Thành! **Sợ:** `⚡ Sét / Cung Thần Lyra`. |
| 5 | **Chiến Binh Giáp Sắt** | Map 1 M10+ | `Giáp Nặng` · Máu cao · `65 Armor` · `ATK 18` | `+5G` | Đỡ đòn cho đàn sau, chịu đạn Vật lý cực tốt. **Sợ:** `⚡ Sét / ☠️ Độc / Tháp Phép`. |
| 6 | **Pháo Thủ / Cung Địch** | Map 1 M12+ | `Bắn Xa` · Máu thấp · `Tầm 180px` · `ATK 11` | `+4G` | Đứng phía sau bầy Flood **bắn tỉa rỉa HP Trụ & Tường từ xa**! **Sợ:** `Pháo Đá / Sol AoE / Cung Lyra`. |
| 7 | **Pháp Sư Hắc Ám** | Map 1 M15+ | `Hắc Ám` · `50 MagicRes` · Hồi `18 HP/s` AoE | `+6G` | Liên tục hồi máu cho đàn quái xung quanh Tường. **Sợ:** `✨ Ánh Sáng / ⚔️ Vật Lý / Pháo Sáng`. |
| 8 | **Golem Băng Giá** | Map 2 M26+ | `❄️ Băng` · Máu rất cao · `40 Armor` · `ATK 22` | `+8G` | Khi đánh trúng Tường/Trụ gây **làm chậm `-25%` tốc bắn Trụ kề trong `2.5s`**. **Sợ:** `🔥 Hỏa / ☠️ Độc`. |
| 9 | **Xe Phá Thành** *(Ram)* | Map 1 M18+ | `Phá Tường` · Siêu trâu · `45 Armor` · `ATK 48` | `+10G` | Gây **`×2.5` sát thương lên Tường Thành & Rào Chông**; trừ `3 City HP` nếu lọt cổng! **Sợ:** `❄️ Băng + ☠️ Độc`. |
| 10 | **Kỵ Sĩ Hắc Ám Tinh Anh** | Map 2+ *(Hiếm)* | `Elite` · Máu cao · `40A / 40M` · `ATK 28` | `+18G` *(+20% SpecMat)* | Tỏa khiên giảm `20%` sát thương cho đồng minh cạnh bên. |

### 3 Map Bosses (Màn 25 · Màn 50 · Màn 75)
1. **Boss Map 1 (Màn 25): Đại Tướng Quân Orc Công Thành** — `HP Cực Cao · Hệ Vật Lý/Phá Tường`. Gầm tăng `+35%` tốc chạy cho đàn Flood & vung chùy AoE đập Tường (`160 DMG`). Rơi **`+45G + 1 Ngọc + 2 Vật Liệu Đặc Biệt + 1 Tinh Chất`**.
2. **Boss Map 2 (Màn 50): Cự Thú Hắc Thiết & Pháp Sư Lịch** — `HP Siêu Cao · Hệ Giáp Nặng/Hắc Ám`. Gọi đàn Xác Sống tràn từ 2 mặt trận Tây + Bắc & phóng tia đóng băng `1` Trụ trong `4s`. Rơi **`+75G + 1 Ngọc + 2 Vật Liệu Đặc Biệt (VR) + 1 Tinh Chất`**.
3. **Final Boss Map 3 (Màn 75): Hắc Long Tận Thế** — `Bay + Hệ Hỏa/Hắc Ám`. Lượn trên cả 3 hướng mặt trận, phun bão lửa thiêu đốt dãy Tường Thành (bức ép dùng *Hero Seraphina / Repair-Over-Time / Tường Thép*) & luân phiên bật Khiên Phép/Vật Lý. Hạ gục = **Victory Toàn Chiến Dịch 3 Map!**

---

## 7. Trạng Thái Phê Duyệt & Cập Nhật Triển Khai (`v1.4`)

- **Toàn bộ Thiết kế (`v1.4`):** Đã chốt xong **Phòng tuyến 3 Lớp (`16` ô `L1` gồm `Sky Net Trap` + `16` ô `L3`)**, **Đội Lính `0.50` ô tăng quân `+1`/wave tới `Max 5` & thăng cấp XP `★1→★3` (`60 / 160 XP`)**, **Đội Cứu Thương Di Động (`Citadel Infirmary`, `1.20` ô, công thức Mana `22 × Star × (0.65 + 0.35 × Mana%)`, nghỉ khi `<10` tới `>=40%`)**, **Chống Quái Bay (`Bat 62` · Wall air slow `-30%` · Citadel AA `18 DMG / 1.2s` · `AIR` badge)**, **Mini-Boss Thuế rớt `SpecMat`**, và **Builder ưu tiên Xây/Dựng tường trước Sửa + Auto-Repair**.
- **Trạng thái triển khai Godot `4.7.2` (`godot/`):** Đã hoàn thiện Chặng 1 gồm **Chiến trường Diorama 2.5D `12×12` (giữ chuột trái kéo xem cụm + nút `CENTER` + Arrow xoay mượt `360°`)**, Huy hiệu Thiên Thể tròn gọn + **Hover Tooltip động** (cả Mobile Healer & `AIR` Wave), Engine `4×5`, và 8 suites Unit Tests headless (`tests/run_tests.gd`).
