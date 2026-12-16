# INTO A LANDLORD — Master Game Design Document (GDD)

> **Phiên bản:** v1.0 (Pre-Production / MVP Blueprint)  
> **Thể loại:** Tactical Grid Roguelike × Slot-Machine Deckbuilder  
> **Cảm hứng cốt lõi:** *Into the Breach* (8×8 deterministic tactics, telegraphing, displacement) × *Luck be a Landlord* (spin deckbuilding, adjacent synergy cascades, escalating rent)  
> **Phong cách hình ảnh:** Sci-Fi Landlord / Mech-District (Top-down Pixel/SVG sắc nét)  
> **Lộ trình kỹ thuật:** Web App MVP (Vite + React + TypeScript) → Bản chính thức trên **Godot 4 (GDScript)**

---

## 1. Executive Summary & Design Pillars

### 1.1. High Concept (Ý tưởng cốt lõi)
Bạn là **Chủ Đất Khu Đô Thị (District Landlord)** trong một siêu đô thị tương lai liên tục bị bầy quái vật khổng lồ (**Vek / Kaiju**) tàn phá. Để giữ khu phố không bị Tập đoàn Địa ốc Liên hành tinh (Galactic Syndicate) siết nợ, bạn vừa phải điều khiển **đội 3 Mech chiến thuật** bảo vệ các tòa chung cư trên bàn cờ **8×8**, vừa phải vận hành **hệ thống Drop-Pod Slot** thả các thực thể kinh tế/cơ giới xuống ngay giữa chiến trường — rồi **dùng chính các cú đẩy, kéo, hoán đổi của Mech** để vừa phá đòn quái vật, vừa sắp xếp các Symbol kề nhau tạo thành những chuỗi combo Tiền Thuê (**Credits — Cr**) bùng nổ!

### 1.2. Ba Trụ Cột Thiết Kế (Design Pillars)
1. **Unified Physics — Một hành động, Hai mục tiêu (Tactics × Economy)**  
   Mọi thao tác dịch chuyển vị trí (**Push / Pull / Swap / Throw**) của Mech đều áp dụng đồng nhất cho **cả Quái vật (Vek) lẫn Slot Symbol**. Cú húc đẩy một *Miner Bot* sang cạnh *Ore Crate* để ăn `+10 Cr` cũng chính là cú húc đẩy lệch góc bắn của con *Firefly* đang nhắm vào tòa Chung Cư.
2. **Deterministic Clarity — Ngẫu nhiên ở đầu lượt, Minh bạch 100% trong lượt**  
   Tính ngẫu nhiên (*RNG*) chỉ xảy ra ở khoảnh khắc **Spin Drop-Pod** và **Vek Spawn**. Ngay khi bước vào **Tactical Phase**, toàn bộ kết quả chiến đấu (sát thương, va chạm, đẩy lùi) và **tổng số Credits sẽ thu hoạch (Payout Preview)** được tính toán và hiển thị trước chính xác 100% — không bao giờ có tỉ lệ trượt (miss) hay sát thương ngẫu nhiên.
3. **Escalating Greed vs. Survival — Lòng tham đối đầu Sinh tồn**  
   *Power Grid* (sinh mạng khu phố) và *Rent Quota* (chỉ tiêu tiền thuê) luôn kéo người chơi về hai cực đối lập: cứu tòa nhà để sống sót, hay mạo hiểm hy sinh 1 ô địa hình/vị trí Mech để ăn chuỗi combo `+45 Cr` kịp đóng Rent cuối vòng?

### 1.3. Unique Selling Points (Điểm khác biệt độc nhất)
- **Bàn cờ 8×8 duy nhất (Shared Tactical Slot-Grid)**: Không tách rời minigame Slot khỏi chiến trường; mọi Symbol quay ra đều là **thực thể vật lý thật** đứng trên lưới 8×8.
- **Cross-Domain Synergies**: Symbol có thể chặn hố *Emerge* của Vek (`Anvil Block`), bẫy nổ biến Vek thành tiền phế liệu (`Proximity Mine`), hợp đồng bảo hiểm cố tình cho Vek phá để nhận tiền đền bù (`Insurance Policy`), hoặc Vek chuyên đi ăn cắp tiền thuê (`Tax-Leech`).
- **Kiến trúc Data-Driven xuyên nền tảng**: Mọi Symbol, Mech, Vek, Relic, District được định nghĩa bằng dữ liệu thuần, hỗ trợ playtest tốc độ cao trên Web MVP trước khi port 1:1 sang Godot 4.

---

## 2. Core Loop & Turn Ruleset (Bàn cờ 8×8)

### 2.1. Cấu trúc một Run hoàn chỉnh
- Một Run gồm **5 Khu Phố (Districts)** có độ khó và **Rent Quota** leo thang; District 5 kết thúc bằng **District Boss**.
- Người chơi khởi đầu với:
  - **City Grid Power:** `6 / 7` (Về `0` = Thua ngay lập tức).
  - **Wallet:** `0 Cr`.
  - **3 Starter Mechs** (Đội *The Evictors*).
  - **Starter Symbol Deck:** `8 Symbols` (`3× Tenant`, `1× Coffee Bot`, `1× Ore Crate`, `1× Miner Bot`, `1× Proximity Mine`, `1× Scrap Coin`).
  - **Landlord Tokens:** `1× Reroll Token`, `1× Removal Token` (dùng trong pha Draft/Shop), và `1× Nudge Charge` hồi mỗi trận (hoặc mỗi 2 lượt).
- **Thời lượng mỗi District (1 Rent Cycle):**
  - District 1–2: **4 Lượt (Turns)**
  - District 3–5: **5 Lượt (Turns)**

### 2.2. Vòng lặp 5 Pha trong mỗi Lượt (Turn State Machine)

```mermaid
stateDiagram-v2
    [*] --> Phase1_SpinTelegraph
    Phase1_SpinTelegraph: Phase 1 - SPIN & TELEGRAPH (Vek khóa mục tiêu, Drop-Pod thả 8-12 Symbol)
    Phase2_Tactical: Phase 2 - TACTICAL PHASE (3 Mech di chuyển/đẩy/kéo, Preview 100%)
    Phase3_Payout: Phase 3 - PAYOUT CASCADE (Quét 8x8 kích hoạt Synergy & cộng Rent)
    Phase4_Enemy: Phase 4 - ENEMY RESOLUTION (Vek ra đòn & báo ô Emerge mới)
    Phase5_Draft: Phase 5 - DRAFT & CYCLE CHECK (Chọn 1/3 Symbol & kiểm tra Rent)

    Phase1_SpinTelegraph --> Phase2_Tactical
    Phase2_Tactical --> Phase3_Payout: End Turn
    Phase3_Payout --> Phase4_Enemy
    Phase4_Enemy --> Phase5_Draft
    Phase5_Draft --> Phase1_SpinTelegraph: Còn lượt
    Phase5_Draft --> RentCheck: Hết lượt District
    RentCheck --> DistrictShop: Đủ Rent hoặc Thế chấp Grid
    RentCheck --> GameOver: Grid Power = 0
    DistrictShop --> Phase1_SpinTelegraph: District kế tiếp
```

### 2.3. Chi tiết từng Pha

#### Phase 1: Spin & Telegraph (Đầu lượt)
1. **Emerge Spawn (từ lượt 2 trở đi):** Các ô có dấu *Emerge* từ lượt trước sẽ bật quái Vek mới lên. Nếu có Mech, Vek khác, hoặc Symbol mang nhãn `HEAVY` đứng đè lên ô đó → **Chặn spawn thành công** (thực thể đè chịu `1 DMG`; Symbol `HEAVY` mất 1 lớp giáp/vỡ nếu HP = 1).
2. **Enemy Move & Telegraph:** Toàn bộ Vek trên bàn cờ di chuyển và khóa hướng tấn công (mũi tên đỏ/vàng có đánh số thứ tự hành động `#1, #2, #3...`).
3. **Slot Spin — Drop-Pod Deployment:**
   - Các Symbol **không mang nhãn `PERSISTENT`** từ lượt trước được thu hồi về Deck (tự động dọn lưới để giữ bàn cờ 8×8 luôn thoáng).
   - Hệ thống xáo **Symbol Deck** và rút ngẫu nhiên `SpinCapacity` Symbol (mặc định **8**, có thể nâng lên tối đa **12**).
   - **Thuật toán chọn ô thả Drop-Pod (Weighted Smart-Drop):**
     - Chỉ thả lên các ô đất trống (`Walkable`, không có Unit/Building/Water/Mountain/Fire).
     - **65% trọng số** ưu tiên các ô nằm trong bán kính Manhattan `<= 2` quanh ít nhất 1 **Apartment** hoặc quanh vùng trung tâm `[1..6, 1..6]` → *đảm bảo mật độ tương tác cao trên bàn cờ 8×8 thay vì rơi rải rác vô nghĩa ở mép bản đồ.*
     - **35% trọng số** phân bố ngẫu nhiên các ô trống còn lại (và riêng Symbol có thẻ `ORE` / `SOLAR` tăng trọng số ở ô địa hình `Ore Vein` / `Solar Pad`).
     - Không bao giờ thả Symbol khóa kín hoàn toàn đường ra của Mech.

#### Phase 2: Tactical Phase (Pha Chiến Thuật — 0% RNG)
- Người chơi tự do thực hiện theo bất kỳ thứ tự nào:
  - **Di chuyển (Move)** cho từng Mech (có thể **Undo Move** miễn phí trước khi thực hiện Action, chuẩn *Into the Breach*).
  - **Hành động (Action / Weapon)** cho từng Mech: mỗi Mech có 1 Action/lượt (bắn, đấm đẩy, kéo, hoán đổi, phóng pháo).
  - **Landlord Nudge (Kỹ năng Chủ Nhà):** Tối đa **1 lần/trận** (nâng cấp tối đa 2) được chọn 1 trong 2 lệnh tức thì:
    - *Evict / Lock:* Khóa 1 Symbol (`PERSISTENT` thêm 1 lượt) hoặc Đẩy 1 Symbol bất kỳ dịch 1 ô.
    - *Emergency Swap:* Hoán đổi vị trí 2 Symbol bất kỳ trên lưới 8×8.
  - **Reset Turn (Time Breach):** 1 lần mỗi District, cho phép hoàn tác toàn bộ lượt về đầu Phase 2 (giống *Into the Breach*).
- **Real-time Preview Overlay (Hiển thị dự báo tức thì):**
  - Khi rê chuột vào 1 hành động Mech, UI hiển thị ngay:
    1. Đường bay, mũi tên Push, icon Bump Damage (`+1`), icon Dead (`SKULL`), hướng bắn mới của Vek sau khi bị lệch.
    2. **Payout Delta Badge**: Ví dụ `Dự kiến Payout: 24 Cr (+11 Cr)` kèm đường nối sáng (synergy tether lines) giữa các cặp Symbol đang kích hoạt combo!

#### Phase 3: Payout Cascade (Thu hoạch kiểu Luck be a Landlord)
- Khi người chơi bấm **End Turn**, trước khi Vek ra đòn, hệ thống quét toàn bộ bàn cờ 8×8 theo thứ tự chuẩn: **từ trên xuống dưới (`y = 0 → 7`), từ trái sang phải (`x = 0 → 7`)**.
- Thứ tự ưu tiên bên trong Payout Cascade (giống *Luck be a Landlord* để đảm bảo tính xác định):
  1. **Step A — Consume / Transform / Buff Triggers:** Các Symbol tương tác kề nhau kích hoạt trước (vd: `Miner Bot` phá `Ore Crate` → cộng `+10 Cr`; `Coffee Bot` cấp `+2 Cr` cho mọi `Tenant` kề; `Solar Panel` gắn hệ số `×2` lên `Apartment` kề; `Repair Drone` hồi 1 HP cho `Apartment` hư hại).
  2. **Step B — Base + Multiplier Payout:** Từng Building (`Apartment`) và Symbol còn sống nhả coin bay lên thanh Rent Meter (`+Cr` pop-up kèm âm thanh pitch tăng dần tạo cảm giác "juicy").
  3. **Step C — Relic Modifiers:** Các Relic toàn cục cộng thưởng cuối pha (vd: *Impact Tax* cộng thưởng dựa trên số cú Bump đã gây ra trong Phase 2).
- *Lưu ý về "Ô Kề" (Adjacency):* Mặc định trong **Into a Landlord**, "kề nhau" là **8 hướng (King's Move / Moore Neighborhood)** đối với hiệu ứng kinh tế (giống *Luck be a Landlord* để dễ xếp combo trên 8×8), và **4 hướng trực giao (Orthogonal)** đối với đẩy/bắn chiến thuật (giống *Into the Breach*). Các trường hợp ngoại lệ (như cùng hàng/cột) được ghi rõ trên thẻ Symbol.

#### Phase 4: Enemy Resolution (Giải quyết Quái)
1. **Environmental Tick:** Ô cháy (`Fire`) gây `1 DMG` cho Unit/Vek đứng trên đó (trừ Mech có khiên hoặc Vek miễn nhiễm lửa).
2. **Vek Attacks (theo thứ tự `#1, #2, #3...`):**
   - Vek thực hiện đòn tấn công theo hướng hiện tại sau khi đã bị Mech đẩy/xoay.
   - Đánh trúng **Apartment**: trừ `1 Grid Power` (nếu Apartment chưa vỡ), biến thành Rubble; nếu đánh vào Symbol thường (không phải `INDESTRUCTIBLE`): phá hủy Symbol đó!
   - *Lưu ý đặc biệt:* Một số Symbol như `Insurance Policy` hoặc `Proximity Mine` kích hoạt hiệu ứng **On Destroyed** ngay trong Phase 4 (trả tiền bảo hiểm hoặc phát nổ giết ngược Vek!).
3. **Emerge Telegraph:** Đánh dấu `1–3` ô đất trống mới làm điểm **Emerge** cho lượt tiếp theo.

#### Phase 5: Draft & Rent Cycle Check
- **Sau mỗi lượt chưa phải lượt cuối (Turn 1 → N-1):** Mở bảng **Symbol Draft** (3 lựa chọn ngẫu nhiên theo tỉ lệ Rarity của District hiện tại). Người chơi có thể:
  - Chọn **1 Symbol** thêm vào Deck.
  - Bấm **Skip** (+`2 Cr` thưởng để khuyến khích giữ Deck gọn).
  - Dùng **Reroll Token** để quay lại 3 lựa chọn mới.
- **Sau lượt cuối của District (Turn N):**
  - Toàn bộ Vek rút lui (Battle Won!).
  - **Rent Check:**
    - Nếu `DistrictRentEarned >= RentQuota`: Trừ `RentQuota`, toàn bộ phần dư (`Surplus = DistrictRentEarned - RentQuota`) cộng vào **Wallet** để tiêu trong **District Shop**!
    - Nếu `DistrictRentEarned < RentQuota` (Thiếu tiền thuê): Áp dụng cơ chế **Grid Mortgage (Thế chấp Điện lưới)** — mỗi phần thiếu đến `25%` Quota (làm tròn lên) sẽ trừ `1 Grid Power` (tối thiểu trừ `1 Grid Power`). Nếu sau khi trừ mà `Grid Power <= 0` → **Game Over (Phá sản / Khu phố sụp đổ)**.
- **District Shop (Giữa các District):** Dùng tiền trong **Wallet** để:
  - Mua **Relic** (giá `20–45 Cr`).
  - Mua **Reactor Core** nâng cấp Mech (giá `25 Cr`, tăng dần `+10 Cr` mỗi lần mua).
  - Mua **Removal Token** (`10 Cr`) để xóa Symbol yếu khỏi Deck.
  - Mua **Grid Repair** (`30 Cr` hồi `+1 Grid Power`).

---

## 3. 8×8 Grid, Terrain & Unified Physics System

### 3.1. Thông số lưới
- Kích thước cố định: **8 cột × 8 hàng** (`x ∈ [0..7]`, `y ∈ [0..7]`), góc nhìn **Top-Down 2.5D** (dễ đọc tọa độ, không bị che khuất ô phía sau như isometric dày đặc, rất hợp với cả React Grid và Godot `TileMapLayer`).
- Mỗi ô `(x, y)` chứa 1 `TerrainType`, 1 trạng thái bề mặt tùy chọn (`TileStatus`: `NONE | FIRE | EMERGE | ACID`), và tối đa 1 `Entity` (`Apartment | Mech | Enemy | Symbol`).

### 3.2. Danh sách Địa hình (Terrain Types)

| Terrain | Đi qua? | Hiệu ứng chiến thuật | Hiệu ứng kinh tế (Slot) |
| :--- | :---: | :--- | :--- |
| **Asphalt (Ground)** | Có | Địa hình chuẩn | Drop-Pod đáp bình thường |
| **Water / Canal** | Mech bay/lội mới qua | Đẩy Vek (không bay) hoặc Symbol xuống nước → **Chìm / Chết ngay lập tức** (Symbol không bị mất khỏi Deck, chỉ mất lượt này) | Không thả Drop-Pod lên nước |
| **Chasm (Hố sâu)** | Chỉ đơn vị Bay | Mọi đơn vị không bay rơi xuống → **Chết ngay lập tức** (kể cả Boss trừ khi miễn nhiễm) | Không thả Drop-Pod |
| **Mountain** | Không | Chắn đạn & chặn Push (gây `+1 Bump DMG`); nhận 2 lần sát thương sẽ vỡ thành `Cracked` → `Ground` | Khi vỡ thành Ground, rớt ngay `1× Ore Crate` miễn phí! |
| **Ore Vein (Mỏ lộ thiên)** | Có | Địa hình mở bình thường | Bất kỳ Symbol nào đứng trên ô này nhận `+1 Cr`; `Miner Bot` đứng lên nhận `+4 Cr` |
| **Solar Pad (Sân Năng lượng)** | Có | Địa hình mở bình thường | Symbol nhóm *Urban* hoặc *Tech* đứng lên nhận `+2 Cr` |
| **Rubble (Đổ nát)** | Có | Sinh ra khi Apartment bị phá | Không còn tạo Rent nền; có thể được `Repair Drone` dọn sạch |

### 3.3. Luật Vật lý Đẩy/Kéo (Unified Push/Pull Physics)
Khi một lực đẩy hướng `(dx, dy)` tác động lên thực thể `A` tại ô `(x, y)` với ô đích `T = (x + dx, y + dy)`:
1. **Kiểm tra miễn nhiễm đẩy:** Nếu `A` là `Apartment`, `Mountain`, hoặc có thuộc tính `IMMOVABLE` (vd: `Anvil Block`, Boss đang gồng) → `A` không di chuyển.
2. **Nếu `T` ngoài bàn cờ (`<0` hoặc `>7`):** `A` dừng lại (không rơi khỏi biên, không chịu bump).
3. **Nếu `T` trống:**
   - `A` trượt sang `T`.
   - Nếu `T` là `Water` / `Chasm` và `A` không có `FLYING`:
     - `Enemy` → Chết ngay lập tức (kích hoạt các Symbol nghe sự kiện *On Enemy Killed* như `Vulture Drone`).
     - `Symbol` → Bị nhấn chìm (không nổ Payout lượt này; nếu có *Insurance Policy* thì vẫn kích hoạt đền bù!).
   - Nếu `A` là `Symbol`, trạng thái `WAS_MOVED_THIS_TURN = true` được bật (để kích hoạt các Relic như *Overtime Magnet*).
4. **Nếu `T` đang chứa thực thể `B` (Va chạm / Bump!):**
   - **Trường hợp đặc biệt — Hazard Symbol (`Proximity Mine`):** Nếu `A` bị đẩy vào `Proximity Mine` (hoặc `Proximity Mine` bị đẩy vào `B`), mìn **phát nổ ngay lập tức** (`2 DMG` lên mục tiêu + nổ lan hoặc thưởng tiền phế liệu).
   - **Va chạm thường (Standard Bump):** Cả `A` và `B` cùng nhận **`1 Bump DMG`** (nếu `B` là `Apartment` → **KHÔNG** trừ Grid Power do Bump của Mech đồng minh để tránh gây ức chế, hoặc chỉ báo đỏ cảnh báo rõ trong Preview nếu Vek bị đẩy đập vào Nhà!).
   - *Quy tắc thân thiện chuẩn Into the Breach:* Nếu `B` là `Apartment`, đẩy Vek đập vào Apartment gây `1 DMG` cho Vek và **gây hư hại 1 HP cho Apartment** (hiện cảnh báo đỏ rực ở Preview để người chơi không đẩy nhầm vào nhà mình!). Ngược lại, đẩy **Symbol nhẹ (`LIGHT`)** đập vào Apartment chỉ dừng êm ái lại sát tường mà **không làm hỏng nhà** — giúp việc đẩy Symbol áp sát Chung Cư để ăn combo cực kỳ mượt mà!

---

## 4. Mech Squad Roster (Đội Starter: "THE EVICTORS")

Mỗi Mech có **HP**, **Move (ô/lượt)**, **1 Vũ khí chính (Primary Weapon)** và **2 nhánh nâng cấp Reactor Core** (1 nhánh tăng sức chiến đấu, 1 nhánh khuếch đại kinh tế Slot).

| Mech | Vai trò | HP | Move | Vũ khí chính (Base) | Tương tác Slot nổi bật | Nâng cấp Core 1 (Combat) | Nâng cấp Core 2 (Economy) |
| :--- | :--- | :---: | :---: | :--- | :--- | :--- | :--- |
| **1. Dozer Mech** *(Cận chiến / Tank)* | Tiền tuyến, ủi Vek & đẩy chuỗi Symbol | 4 | 3 | **Hydraulic Ram**: Đánh 1 ô kề (4 hướng), gây `2 DMG` và **Push 1 ô** | Đẩy thẳng cả **hàng 2 Symbol** nếu nâng cấp, hoặc đẩy Symbol `LIGHT` áp sát Chung Cư không gây hại nhà | **Heavy Piston** (`+1 DMG` & đẩy được cả mục tiêu `HEAVY`) | **Bulldozer Bonus** (Symbol bị Dozer đẩy nhận `+3 Cr` lượt này) |
| **2. Crane Mech** *(Điều phối / Control)* | Kéo Vek phá chiêu, gắp xếp combo Symbol từ xa | 3 | 4 | **Mag-Grapple**: Bắn thẳng (tầm tối đa 5 ô) vào mục tiêu đầu tiên, **Kéo lại sát mặt** (không gây DMG lên đồng minh/Symbol) | Công cụ **số 1 để kéo Symbol** từ góc xa về cụm combo quanh Chung Cư, hoặc kéo Vek rơi xuống Nước | **Shock Winch** (Kéo trúng Vek gây `1 DMG` & đẩy lệch 1 ô nếu va chạm) | **Twin Hook** (Cho phép chọn chế độ **Swap** đổi chỗ với Symbol trong tầm 4 ô!) |
| **3. Payday Artillery** *(Pháo tầm xa)* | Pháo kích vượt vật cản, đẩy tản 4 hướng | 2 | 3 | **Coin-Mortar**: Bắn pháo vượt địa hình (tầm 2–6 ô), gây `1 DMG` vào tâm và **Push 4 ô kề ra ngoài 1 ô** | Bắn vào ô trống giữa cụm Symbol để **tách/đẩy đồng loạt 4 Symbol** vào đúng vị trí kề Chung Cư & Vek! | **Concussion Shell** (`+1 DMG` tại tâm, không gây DMG lên Apartment/Symbol đồng minh) | **Dividend Splash** (Mọi Symbol bị sóng đẩy của pháo chạm tới được `+2 Cr`) |

> **Thiết kế mở rộng sau MVP (Future Squads cho bản Godot 4):**
> - *Squad 2 — "Hazard Corp":* Chuyên lửa, mìn và phá hủy (`Insurance` + `Proximity Mine` build).
> - *Squad 3 — "Quantum Brokers":* Chuyên Teleport & nhân bản Symbol tạm thời.

---

## 5. Slot Symbol Catalog (20 Symbols cho MVP)

Mỗi Symbol thuộc 1 trong 4 độ hiếm: **Common (C)**, **Uncommon (U)**, **Rare (R)**, **Special (S — sinh ra bởi hiệu ứng)**.  
Thuộc tính vật lý gồm: `LIGHT` (đẩy vào nhà không gây hại), `HEAVY` (chặn được ô Emerge, chịu được 1 lần đè), `HAZARD` (kích nổ khi va chạm), `PERSISTENT` (ở lại trên bàn cờ sang lượt sau thay vì thu về Deck).

### Nhóm A: Đô thị & Cư dân (Urban / Apartment Synergy)
| # | Tên Symbol | Rarity | Base Cr | Tags | Hiệu ứng Kinh tế & Chiến thuật (8-hướng kề) |
| :---: | :--- | :---: | :---: | :--- | :--- |
| 1 | **Tenant** *(Cư dân)* | C | `1` | `LIGHT`, `URBAN` | `+2 Cr` nếu đứng kề ít nhất 1 **Apartment** nguyên vẹn. |
| 2 | **Coffee Bot** *(Xe Cà phê)* | C | `1` | `LIGHT`, `URBAN` | Mỗi `Tenant` đứng kề nhận thêm `+2 Cr` (cộng dồn). |
| 3 | **Solar Panel** *(Pin Mặt trời)* | U | `1` | `LIGHT`, `TECH` | Nhân **`×2`** tiền thuê của mọi **Apartment** đứng kề (tối đa 1 lần `×2`/nhà). Đứng trên `Solar Pad` nhận thêm `+2 Cr`. |
| 4 | **Repair Drone** *(Drone Sửa chữa)* | U | `1` | `LIGHT`, `TECH` | Nếu đứng kề **Apartment bị hư hại** hoặc **Mech mất máu**: hồi `1 HP` cho mục tiêu đó và nhận `+4 Cr`. |
| 5 | **Penthouse Module** *(Căn hộ Cao cấp)* | R | `3` | `HEAVY`, `PERSISTENT`, `URBAN` | Ở lại bàn cờ suốt District. Nhận `+2 Cr` cho mỗi **Apartment** hoặc `Tenant` đứng kề. Nếu bị Vek phá → mất `0 Grid Power` nhưng mất khỏi trận này. |

### Nhóm B: Khai khoáng & Công nghiệp (Industrial / Transform Synergy)
| # | Tên Symbol | Rarity | Base Cr | Tags | Hiệu ứng Kinh tế & Chiến thuật |
| :---: | :--- | :---: | :---: | :--- | :--- |
| 6 | **Scrap Coin** *(Xu Phế liệu)* | C | `2` | `LIGHT`, `COIN` | Đơn giản, ổn định. Nhận thêm `+1 Cr` nếu bị Mech đẩy/kéo trong lượt. |
| 7 | **Ore Crate** *(Thùng Quặng)* | C | `1` | `LIGHT`, `ORE` | Nếu bị `Miner Bot` kích hoạt HOẶC bị trúng đạn/va chạm mạnh → **Vỡ** và thưởng ngay `+8 Cr` (vẫn quay lại Deck ở lượt sau trừ khi bị phá vĩnh viễn bởi Vek). |
| 8 | **Miner Bot** *(Robot Đào mỏ)* | C | `1` | `LIGHT`, `TECH` | Tự động đập vỡ mọi `Ore Crate` đứng kề ở Payout (`+8 Cr`/thùng) và nhận `+4 Cr` nếu đứng trên địa hình `Ore Vein`. |
| 9 | **Anvil Block** *(Khối Đe Titan)* | U | `2` | `HEAVY`, `IMMOVABLE` | **Chặn ô Emerge** không bị vỡ! Khi Vek bị đẩy đập vào `Anvil Block` → Vek chịu **`+2 Bump DMG`** (thay vì +1) và thưởng `+4 Cr`. |
| 10 | **Refinery** *(Nhà máy Lọc)* | R | `2` | `HEAVY`, `TECH` | Nhân **`×2`** giá trị của mọi `Ore Crate`, `Scrap Coin` và `Miner Bot` đứng kề. |

### Nhóm C: Bẫy & Quân sự (Tactical Combat Traps)
| # | Tên Symbol | Rarity | Base Cr | Tags | Hiệu ứng Kinh tế & Chiến thuật |
| :---: | :--- | :---: | :---: | :--- | :--- |
| 11 | **Proximity Mine** *(Mìn Cận chiến)* | C | `0` | `LIGHT`, `HAZARD` | Khi Vek bước vào hoặc bị đẩy va vào (hoặc bị Mech đẩy vào Vek): **Nổ gây `2 DMG`** lên Vek đó và thưởng `+4 Cr` tiền phế liệu! Nếu hết lượt chưa nổ: tự trả `+1 Cr`. |
| 12 | **Holo-Decoy** *(Mồi nhử Ảo ảnh)* | U | `1` | `LIGHT`, `TECH` | Mọi Vek đang đứng cách `<= 2` ô sẽ ưu tiên nhắm vào `Holo-Decoy` ở lượt nó spawn. Nếu hứng trọn 1 đòn đánh của Vek mà cứu được nhà → thưởng `+6 Cr`! |
| 13 | **Turret Pod** *(Tháp Pháo Mini)* | U | `1` | `HEAVY`, `TECH` | Ở cuối Payout (trước Enemy Phase), tự động bắn `1 DMG` vào 1 Vek gần nhất trong 4 hướng thẳng (tầm 3 ô). Nếu giết được Vek → thưởng `+5 Cr`. |
| 14 | **EMP Capacitor** *(Tụ Điện EMP)* | R | `2` | `LIGHT`, `HAZARD`, `TECH` | Khi bị Mech đẩy trúng hoặc bắn trúng: phát xung 4 ô kề, **Hủy chiêu (Cancel Attack)** của mọi Vek đứng kề (không mất Payout của chính nó)! |
| 15 | **Bumper Pad** *(Đệm Phản lực)* | U | `2` | `LIGHT`, `TECH` | Khi bất kỳ thực thể nào bị đẩy va vào `Bumper Pad`, nó **nảy ngược/trượt thêm 1 ô** theo hướng đẩy và cộng `+3 Cr` vào Payout! |

### Nhóm D: Tài chính & Rủi ro cao (High-Risk Economy)
| # | Tên Symbol | Rarity | Base Cr | Tags | Hiệu ứng Kinh tế & Chiến thuật |
| :---: | :--- | :---: | :---: | :--- | :--- |
| 16 | **Insurance Policy** *(Hợp đồng Bảo hiểm)* | U | `0` | `LIGHT`, `FINANCE` | **Cố tình cho địch đánh!** Nếu bị Vek phá hủy (hoặc bị đẩy xuống Nước/Lửa), kích hoạt đền bù ngay **`+14 Cr`**! |
| 17 | **Vulture Drone** *(Drone Tái chế)* | U | `1` | `LIGHT`, `TECH` | Mỗi khi có **1 Vek bị tiêu diệt** ở khoảng cách `<= 2` ô (bất kỳ lúc nào trong lượt), cộng vĩnh viễn cho lượt đó `+6 Cr`. |
| 18 | **Vault Safe** *(Két Sắt)* | R | `5` | `HEAVY`, `PERSISTENT`, `FINANCE` | Tạo `5 Cr` mỗi lượt và tích thêm `+2 Cr` cho mỗi lượt sống sót liên tiếp trên bàn cờ. **Rủi ro:** Vek ưu tiên tấn công Két Sắt nếu đứng gần; bị vỡ = mất tiền tích lũy! |
| 19 | **Tax Auditor** *(Thanh tra Thuế)* | R | `2` | `LIGHT`, `FINANCE` | Cộng thêm **`+2 Cr` cho MỖI Symbol khác loại** đứng kề nó (tối đa 8 ô kề = `+18 Cr` nếu xếp khéo!). |
| 20 | **Golden Core** *(Lõi Vàng Liên hành tinh)* | R | `4` | `HEAVY`, `FINANCE` | Nhân **`×2`** Payout của toàn bộ **4 ô trực giao** (trên/dưới/trái/phải) xung quanh nó. Cực kỳ giá trị để đẩy vào giữa cụm *Apartment + Vault Safe + Tax Auditor*. |

---

## 6. Vek Enemy Roster & District Bosses

### 6.1. 6 Loại Quái Vek chuẩn

| # | Tên Vek | HP | Move | Xuất hiện từ | Đòn đánh Telegraph | Mục tiêu ưu tiên & Nguy cơ Kinh tế |
| :---: | :--- | :---: | :---: | :---: | :--- | :--- |
| 1 | **Firefly** | 3 | 2 | District 1 | Bắn tia thẳng 1 hướng (tới khi gặp vật cản), `1 DMG` (District 3+: `2 DMG`) | Dễ bị đẩy lệch 1 ô để bắn trượt nhà — hoặc bắn hộ vào *Ore Crate* / *Insurance Policy* / Vek khác! |
| 2 | **Leaper** | 2 | 4 (Nhảy) | District 1 | Cận chiến 1 ô (`2 DMG`) + **Web (Trói chân)** mục tiêu không cho di chuyển (vẫn Action được) | Nhảy thẳng vào Mech hoặc Apartment; rất dễ giết bằng Bump Damage (`2 HP`). |
| 3 | **Beetle** | 4 | 2 | District 2 | Húc thẳng dọc hàng/cột tới khi đụng vật cản (`2 DMG` + **Push 1 ô**) | Nguy hiểm vì có thể đẩy tung đội hình Symbol của bạn khỏi vị trí combo! |
| 4 | **Scarab** | 2 | 3 | District 2 | Bắn pháo tầm xa (vượt vật cản), `1 DMG` vào 1 ô mục tiêu | Nhắm thẳng vào các cụm Apartment xa; cần Crane/Artillery đẩy lệch tâm bắn. |
| 5 | **Tax-Leech** *(Đặc thù)* | 3 | 3 | District 3 | Hút năng lượng ô kề (`1 DMG`) + **Đánh cắp `6 Cr`** từ Rent Meter nếu không bị chặn/giết! | **Ưu tiên nhắm vào Symbol có Payout cao nhất** trên bàn cờ thay vì Apartment — ép người chơi bảo vệ bộ máy kinh tế! |
| 6 | **Burrower** | 4 | 3 | District 4 | Tấn công ngang 3 ô trước mặt (`2 DMG`), lặn xuống đất đổi chỗ khi chịu sát thương | Rất mạnh về diện rộng; cần dùng `Anvil Block`, `EMP Capacitor`, hoặc đẩy xuống nước. |

### 6.2. District Boss (District 5 — Final Battle)
- **THE FORECLOSER (Sứ giả Siết nợ)** — `8 HP`, `Move 3`, `IMMOVABLE` khi chưa bị EMP:
  - **Telegraph 1 (Demolition Slam):** Đập sập 1 vùng chữ thập (`+`) xung quanh, gây `2 DMG`.
  - **Telegraph 2 (Rent Hike):** Nếu kết thúc Enemy Phase mà chưa nhận sát thương nào trong lượt, tăng thêm **`+15 Cr` vào Rent Quota** của trận!
  - **Bounty:** Tiêu diệt *The Forecloser* trước khi hết lượt 5 thưởng ngay **`+60 Cr`** và mở khóa Chiến thắng Hoàn hảo (Perfect Victory).

---

## 7. Relics / Landlord Perks (10 Relics cho MVP)

Relic là vật phẩm bị động mua ở **District Shop** (hoặc rơi thưởng khi hoàn thành thử thách phụ trong trận như *"Không mất Grid Power"*).

| # | Tên Relic | Giá (Cr) | Hiệu ứng bị động |
| :---: | :--- | :---: | :--- |
| 1 | **Impact Tax** *(Thuế Va chạm)* | `25` | Mỗi khi gây **Bump Damage** lên Vek, nhận ngay `+3 Cr`. |
| 2 | **Overtime Magnet** *(Nam châm Tăng ca)* | `25` | Mọi Symbol bị Mech **Push / Pull / Swap** trong lượt nhận `+2 Cr` ở Payout. |
| 3 | **Extended Drop-Pod** *(Khoang Thả Mở rộng)* | `35` | Tăng **Spin Capacity** thêm `+2` Symbol mỗi lượt (từ 8 → 10). |
| 4 | **Eviction Notice** *(Lệnh Trục xuất)* | `30` | Mỗi khi Vek bị đẩy rơi xuống **Water / Chasm**, nhận ngay `+8 Cr`. |
| 5 | **Reinforced Zoning** *(Quy hoạch Gia cố)* | `30` | Mọi **Apartment** có thêm `1 Shield` khi bắt đầu mỗi District (chặn đòn đầu tiên). |
| 6 | **Compound Interest** *(Lãi kép)* | `35` | Cuối mỗi District, nhận thêm `+20%` tiền lãi tính trên số dư **Wallet** hiện tại. |
| 7 | **Heavy Logistics** *(Hậu cần Hạng nặng)* | `25` | Chặn 1 ô **Emerge** thành công sẽ thưởng `+5 Cr` và không gây sát thương lên Mech/Symbol đè ô đó. |
| 8 | **Emergency Nudge Core** *(Lõi Điều phối)* | `30` | Tăng số lần dùng **Landlord Nudge** lên `1 lần MỖI LƯỢT` (thay vì 1 lần/trận). |
| 9 | **Syndicate Insurance** *(Bảo hiểm Tập đoàn)* | `35` | Mỗi khi một Symbol của bạn bị Vek phá hủy, nhận `+5 Cr` (cộng dồn với *Insurance Policy*!). |
| 10 | **Golden Grid** *(Lưới điện Hoàng kim)* | `40` | Mỗi điểm **Grid Power** hiện có cộng thêm `+1 Cr` vào Payout mỗi lượt (6 Grid = `+6 Cr/lượt`). |

---

## 8. Economy, Rent Curve & Balancing Math

### 8.1. Bảng đường cong 5 Districts (1 Full Run)

| District | Số lượt | Số Vek đầu trận | Số Apartments | **Rent Quota** | Yêu cầu trung bình/lượt | Kỳ vọng Thu nhập/lượt (Chơi tốt) | Dự kiến Surplus vào Shop |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **1 — Outer Slums** | 4 | 3 | 6 | **50 Cr** | `12.5 Cr` | `16–22 Cr` | `15–35 Cr` |
| **2 — Foundry Ring** | 4 | 3 (+1 Emerge) | 6 | **95 Cr** | `23.8 Cr` | `28–38 Cr` | `20–55 Cr` |
| **3 — Corporate Mid-Tier** | 5 | 4 (+Tax-Leech) | 6 | **175 Cr** | `35.0 Cr` | `42–55 Cr` | `35–95 Cr` |
| **4 — Neon Spire** | 5 | 4 (+Burrower) | 7 | **290 Cr** | `58.0 Cr` | `68–85 Cr` | `50–130 Cr` |
| **5 — Apex Citadel (Boss)** | 5 | 3 + **Boss** | 7 | **450 Cr** | `90.0 Cr` | `95–130 Cr` | *Victory!* |

### 8.2. Kiểm chứng cân bằng Toán học (Sanity Check)
- **District 1 (Turn 1 với Starter Deck):**
  - `6 Apartments` = `6 Cr`
  - `3 Tenants` (2 cái cạnh nhà) = `7 Cr`
  - `1 Coffee Bot` (kề 2 Tenants) = `5 Cr`
  - `1 Miner Bot` + `1 Ore Crate` (được Dozer/Crane đẩy kề nhau) = `10 Cr`
  - `1 Scrap Coin` = `2 Cr`
  - **Tổng Turn 1 ≈ `20–30 Cr`** khi tối ưu (và `~13–15 Cr` nếu không xếp gì) → Đạt `50 Cr` trong 4 lượt cực kỳ công bằng cho người mới, đồng thời thưởng xứng đáng cho người biết đẩy Symbol xếp combo!
- **District 4–5 (Late-Game Engine):**
  - Khi Deck đã được cắt tỉa (bỏ bớt `Scrap Coin`/`Tenant` thừa bằng Removal Token) và sở hữu `Solar Panel`, `Golden Core`, `Tax Auditor`, `Refinery` + 3–4 Relics:
  - Một cụm 1 `Golden Core` kề 2 `Apartment` (đã `×2` bởi `Solar Panel`) + `Vault Safe` (`9 Cr`) + `Tax Auditor` (`+12 Cr`) có thể dễ dàng nổ **`65–110 Cr` chỉ trong 1 lượt Payout**!
- **Tỉ lệ Rarity khi Draft Symbol:**
  - District 1: `75% Common / 22% Uncommon / 3% Rare`
  - District 2–3: `55% Common / 35% Uncommon / 10% Rare`
  - District 4–5: `35% Common / 45% Uncommon / 20% Rare`

---

## 9. Art Direction, UI/UX & Readability Spec

### 9.1. Phong cách Hình ảnh (Sci-Fi Landlord / Mech-District)
- **Tông màu chủ đạo:**
  - Nền đô thị Sci-Fi: Xanh đen công nghiệp (`#0F172A`, `#1E293B`) làm nền để các thực thể nổi bật tuyệt đối.
  - **Kinh tế / Credits / Synergy:** Vàng kim (`#F59E0B`, `#FDE047`) và Xanh ngọc lục bảo (`#10B981`).
  - **Đe dọa / Vek Telegraph:** Đỏ cảnh báo (`#EF4444`) và Cam phát sáng (`#F97316`).
  - **Mech Đồng minh & Push Preview:** Xanh Cyan (`#38BDF8`, `#06B6D4`).
- **Ngôn ngữ tạo hình (Silhouette Readability trên 8×8):**
  - **Apartments:** Khối nhà cao tầng có cửa sổ sáng đèn vàng (đèn tắt = nhà hỏng/Rubble).
  - **Mechs:** Viền Cyan sáng, đổ bóng rõ, hiển thị chấm năng lượng nhỏ cho biết còn Action hay chưa (`●` xanh = chưa hành động, xám = đã xong).
  - **Slot Symbols:** Đặt trên khung **bệ tròn/lục giác phát sáng nhẹ** (Drop-Pod Base) với icon SVG/Pixel cực rõ + **huy hiệu số Cr ở góc dưới phải** (`+2`, `×2`) để phân biệt ngay lập tức với Quái và Mech!
  - **Vek Enemies:** Viền đỏ/tím sắc nhọn, hiển thị thanh HP dạng khối ô vuông (`■ ■ ■`) + **mũi tên Telegraph** vẽ đè rõ nét có số thứ tự tấn công `#1, #2...`.

### 9.2. Bố cục màn hình (16:9 Layout Wireframe)

```text
+---------------------------------------------------------------------------------+
| [DISTRICT 2/5]  [TURN 2/4]   [GRID: ■■■■■■]   [RENT: 42 / 95 Cr (+24 PREVIEW)]  |
|                 [WALLET: 18 Cr]   [RELICS: (I)(M)(E)...]     [RESET TURN] [?]   |
+---------------------------------------------------------------------------------+
|                       |                                    |                    |
|   LEFT PANEL          |         8x8 TACTICAL GRID          |   RIGHT PANEL      |
|   (Squad & Deck)      |      (Drop-Pod Slot + Combat)      |   (Inspector)      |
|                       |                                    |                    |
|  [Dozer Mech   4/4]   |  +--+--+--+--+--+--+--+--+         |  Hovered Entity:   |
|   Move:3 | Ram (Push) |  |..|..|AP|AP|..|..|..|..|         |  [Miner Bot]       |
|                       |  |..|M1|..|SY|VE|..|..|..|         |  Base: +1 Cr       |
|  [Crane Mech   3/3]   |  |..|..|..|SY|..|..|AP|..|         |  Tags: LIGHT, TECH |
|   Move:4 | Grapple    |  |..|..|WA|WA|..|M2|..|..|         |  Effect: Breaks    |
|                       |  |..|..|..|..|..|..|..|..|         |  adjacent Ore      |
|  [Artillery    2/2]   |  |..|AP|..|..|VE|..|..|..|         |  Crates (+8 Cr).   |
|   Move:3 | Mortar     |  |..|..|M3|..|..|..|..|..|         |                    |
|                       |  |..|..|..|..|..|..|..|..|         |  LIVE PAYOUT LOG:  |
|  [LANDLORD NUDGE: 1]  |  +--+--+--+--+--+--+--+--+         |  • Apartments: +6  |
|  [DECK: 11 Symbols]   |                                    |  • Miner->Ore: +9  |
|                       |  [ UNDO MOVE ]      [ END TURN ▶ ] |  • Tenants:   +9   |
+---------------------------------------------------------------------------------+
```

### 9.3. Game Feel ("Juice") & Audio Design
- **Spin Drop-Pod:** Đầu mỗi lượt, các Drop-Pod lao từ trên xuống theo nhịp stagger (`40ms`/pod) kèm tiếng *thud* cơ khí nhẹ + vòng sóng nhỏ trên mặt đất.
- **Push & Bump:** Hit-stop `50ms`, rung nhẹ camera (`3px` screen shake), tia lửa khi va chạm, tiếng *clank* kim loại.
- **Payout Cascade:** Quét từng ô sáng viền vàng theo nhịp tăng tốc dần (`180ms → 90ms`), chữ `+Cr` nảy lên và bay về thanh Rent Meter kèm hợp âm synth tăng tone (pentatonic pitch escalation giống *Luck be a Landlord* / *Balatro*).

---

## 10. Technical Architecture (Web App MVP → Godot 4 Porting Plan)

Để **Phase 2 (Web App MVP)** đóng vai trò là công cụ playtest & xác thực logic chính xác 100% cho **Phase 3 (Godot 4)**, toàn bộ hệ thống tuân thủ nguyên tắc **Headless Deterministic Simulation Core**:

```mermaid
flowchart TB
    DATA["Shared Data Definitions (JSON / Godot .tres): symbols, mechs, enemies, relics, districts"]
    CORE["Pure Simulation Engine (Zero UI): BoardState + PhysicsResolver + PayoutResolver + EnemyAI"]
    EVENTS["Ordered Event Queue: MoveEvent, PushEvent, BumpEvent, PayoutTickEvent, AttackEvent"]
    WEB["Phase 2: Web App MVP (Vite + React + TypeScript + SVG/Canvas + WebAudio)"]
    GODOT["Phase 3: Godot 4 Production (GDScript + TileMapLayer 8x8 + AnimationPlayer + AudioStream)"]

    DATA --> CORE
    CORE --> EVENTS
    EVENTS --> WEB
    EVENTS --> GODOT
```

### 10.1. Kiến trúc Web App MVP (Phase 2)
- **Stack:** Vite + React 19 + TypeScript + Tailwind CSS (hoặc CSS Modules) + Web Audio API synthesizer (không cần file mp3 bên ngoài).
- **Cấu trúc thư mục sạch:**
  - `src/data/` — 5 file JSON dữ liệu (`symbols.json`, `mechs.json`, `enemies.json`, `relics.json`, `districts.json`).
  - `src/engine/` — Pure TypeScript (không import React/DOM):
    - `types.ts` — Toàn bộ model trạng thái.
    - `rng.ts` — Seeded PRNG (Mulberry32) để **replay & debug 100% tái lập được**.
    - `physics.ts` — Giải quyết Move, Push, Pull, Swap, Bump, Water/Chasm, Mine Explosion.
    - `payout.ts` — Quét 8×8 theo thứ tự chuẩn, trả về cả `PayoutSummary` (cho Live Preview) lẫn danh sách `PayoutTickEvent` (cho Animation Cascade).
    - `enemyAI.ts` — Thuật toán chọn mục tiêu & tạo Telegraph của 6 Vek + Boss.
    - `reducer.ts` — State Machine chuyển pha + Undo Move / Reset Turn snapshot.
  - `src/ui/` — Render bàn cờ 8×8, mũi tên SVG Telegraph, Synergy Tether lines, HUD, Draft/Shop modal.
  - `tests/` — Vitest unit tests kiểm chứng từng quy tắc vật lý, combo Symbol, và kịch bản Rent Check.

### 10.2. Bản đồ Port 1:1 sang Godot 4 (Phase 3)

| Module Web MVP (TypeScript) | Tương ứng trên Godot 4 (GDScript) | Ghi chú triển khai |
| :--- | :--- | :--- |
| `src/data/*.json` | Custom `Resource` (`.gd` + `.tres`) hoặc nạp trực tiếp JSON | Dùng chung schema trong `data_schema_spec.md` |
| `BoardState` (8×8 array) | `BoardState.gd` (`RefCounted` pure logic) + `TileMapLayer` (render) | Giữ `BoardState.gd` tách khỏi `Node` để dễ clone tính **Live Preview** y hệt bản TS! |
| `physics.ts` / `payout.ts` | `PhysicsResolver.gd` / `PayoutResolver.gd` | Chạy đồng bộ trả về `Array[SimEvent]` |
| `Event Queue` → React Animations | `EventPlayer.gd` dùng `Tween` + `await` nối tiếp | Phát animation Push/Bump/Payout Cascade mượt mà 60 FPS |
| `Undo Move / Reset Turn` | `StateSnapshot` (Deep copy `BoardState`) | 100% deterministic nhờ Seeded `RandomNumberGenerator` |

---

## 11. Các bước tiếp theo sau khi duyệt GDD
1. **Review & Chỉnh sửa GDD:** Anh xem qua danh sách 3 Mech, 20 Symbol, 6 Vek, 10 Relic và đường cong Rent; chốt lại những điểm muốn thêm/bớt.
2. **Phase 2 (Web App MVP):** Khởi tạo dự án Vite + React + TypeScript, triển khai `src/engine/` trước (kèm unit test tự động cho Physics & Payout), sau đó dựng giao diện 8×8 Sci-Fi Mech-District hoàn chỉnh để anh chơi thử trực tiếp.
3. **Playtest & Balance Tuning:** Chơi thử 3–5 run trên Web MVP, tinh chỉnh chỉ số JSON cho đến khi core loop thật sự "cuốn".
4. **Phase 3 (Godot 4):** Khởi tạo project Godot 4, port thẳng dữ liệu JSON đã cân bằng + bộ `Resolver` sang GDScript, nâng cấp đồ họa pixel art, shader và hiệu ứng âm thanh hoàn chỉnh.
