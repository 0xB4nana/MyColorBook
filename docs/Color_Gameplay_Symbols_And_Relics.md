# Thiết kế máy quay màu sắc · Symbol và Relic

Bản thiết kế đã hiệu chỉnh theo đối chiếu chuẩn **Luck be a Landlord (LBAL)** cho vòng lặp **Ari & Nami · Storybook Color Defense**. Danh mục gồm **43 loại Symbol được đánh số** (`S01–S43`: toàn bộ 31 Symbol hỗ trợ được làm lại theo đồ vật đời thường, dụng cụ vẽ, túi/cặp và thú cổ tích, gắn ID LBAL chuẩn) và **28 Relic** (`R01–R28`), cùng các Symbol Trụ (`T01–T12`) và Nhà Quân (`B01–B06`). Tiền quay, thuế 30 wave, giao diện 5 tab, Bench dự bị, Mô hình A và bảng gộp trụ đầy đủ xem tại [Concept gameplay màu sắc](Color_Gameplay_Design.md) và [Đặc tả 12 Trụ, Gộp Trụ & 6 Nhà Quân](Color_Tower_Merge_And_Barracks_Spec.md).

## Hướng thiết kế

Luck be a Landlord tạo quyết định qua ba lớp: Symbol tương tác khi hiện trên lưới (dựa trên những đồ vật và sinh vật gần gũi dễ hiểu ngay từ trực giác), người chơi quyết định nhận/gỡ Symbol sau mỗi lượt, và Item tác động từ ngoài lưới. Áp vào game màu sắc, ba lớp đó lần lượt là kiếm sắc tố & tìm công thức, xây bộ đồ họa cụ & thú cưng hỗ trợ Họa sĩ / Thợ xây / Nhà nghiên cứu, rồi dùng Relic để định hướng cả máy quay lẫn phòng tuyến. [Gameplay tham khảo](https://luck-be-a-landlord.fandom.com/wiki/Luck_be_a_Landlord) · [Symbol tham khảo](https://luck-be-a-landlord.fandom.com/wiki/Symbols) · [Item tham khảo](https://luck-be-a-landlord.fandom.com/wiki/Items) · [Press kit của TrampolineTales](https://trampolinetales.com/lbal/presskit)

## Đối chiếu với Luck be a Landlord

### Quy mô danh mục gốc

Press kit của TrampolineTales công bố **152 Symbol và 227 Item**. Wiki phân 227 Item thành **113 Item thuộc bốn bậc thường, 113 Essence và 1 mục Special**. Các con số dưới đây là số loại trong danh mục. [Press kit chính thức](https://trampolinetales.com/lbal/presskit#features) · [Danh mục Symbol gốc](https://luck-be-a-landlord.fandom.com/wiki/Symbols) · [Danh mục Item gốc](https://luck-be-a-landlord.fandom.com/wiki/Items) · [Danh mục Essence gốc](https://luck-be-a-landlord.fandom.com/wiki/Essences)

| Bậc hoặc nhóm | Symbol gốc | Item gốc |
|---|---:|---:|
| Common | 43 | 50 |
| Uncommon | 55 | 30 |
| Rare | 38 | 23 |
| Very Rare | 9 | 10 |
| Special | 7 | 1 |
| Essence | 0 | 113 |
| **Tổng** | **152** | **227** |

| Mốc để so | Luck be a Landlord | Concept màu sắc (Bản hiệu chỉnh) |
|---|---|---|
| Deck khởi đầu | 5 Symbol | 7 quân gốc (`S13, S37, S01–S05`) + **`2 × Symbol Trụ Common`** (tổng 9 quân) |
| Danh mục Symbol | 152 loại | 43 loại được đánh số (100% có ID LBAL đối chiếu) + **4 bậc Symbol Trụ & 2 bậc Symbol Nhà** |
| Danh mục Item / Relic | 227 mục, gồm cả Essence và Special | 28 Relic |
| Mốc nhận Item / Relic | Sau khi trả tiền thuê | Sau khi xử lý thuế mỗi 5 wave (6 kỳ / 30 wave) |

Nguồn cho cấu trúc lượt và cách nhận Item gốc. [Vòng chơi LBAL](https://luck-be-a-landlord.fandom.com/wiki/Luck_be_a_Landlord) · [Luật chọn Symbol](https://luck-be-a-landlord.fandom.com/wiki/Symbols) · [Luật nhận Item](https://luck-be-a-landlord.fandom.com/wiki/Items)

### Symbol gốc và cơ chế tương ứng trong concept

| Symbol gốc | ID LBAL | Bậc gốc | Cách hoạt động trong LBAL | Đối chiếu trực diện với concept màu sắc |
|---|---|---|---|---|
| Coin | `coin` | Common | Trả 1 Coin khi xuất hiện. | **`S01–S05`** trả `+1` màu tương ứng (**kể cả `+1 Đen` & `+1 Trắng`**). |
| Key + Lockbox / Safe | `key`, `lockbox`, `safe` | Common / Rare | Key mở Lockbox/Safe ở ô kề và tự rời bàn; hòm trả thưởng lớn. | **`S15 Chìa Khóa Hộp Màu`** mở **`S16 Hộp Màu Khóa`**, **`S23 Cặp Sách`** hoặc **`S43 Rương Sơn Cổ`**. |
| Seed + Rain → Flower + Bee | `seed`, `rain`, `flower`, `bee` | Common / Uncommon | Hạt gặp Mưa nở thành Hoa; Hoa được Mưa & Ong nhân thưởng. | **`S20 Hạt Hoa Màu`** gặp **`S24 Xô Nước Rửa Cọ`** nở ngay thành **Hoa Màu**, được **`S32 Chú Ong Thợ Màu`** & **`S24`** nhân `×2`. |
| Bar of Soap → Bubble + Goldfish | `bar_of_soap`, `bubble`, `goldfish` | Common / Uncommon | Xà phòng sinh Bong bóng; Cá vàng đớp vỡ Bong bóng ăn thưởng lớn. | **`S26 Cục Xà Phòng Màu`** sinh **Bong Bóng Màu**; **`S30 Cá Vàng Trong Chậu`** đớp vỡ để trả màu & làm chậm Quái cướp. |
| Cat + Milk | `cat`, `milk` | Common / Rare | Mèo uống Sữa ở ô kề để tăng vĩnh viễn giá trị trả về. | **`S42 Mèo Nếm Mực`** uống **`S31 Lọ Sữa Tươi`** để tăng vĩnh viễn `+1` màu trả về & buff **Nami**. |
| Dog + Human | `dog`, `bounty_hunter` | Common | Chó ở cạnh người (Thợ mỏ, Đầu bếp…) trả thưởng thêm. | **`S17 Chó Săn Dấu`** kề nhân vật người (`Họa sĩ, Thợ xây, Nhà nghiên cứu`) trả `+1` màu & đánh dấu Quái cướp. |
| Magpie | `magpie` | Common | Trừ nhẹ mỗi lượt rồi cứ 4 lượt trả cục thưởng lớn. | **`S29 Chim Ác Là Tham Màu`** ăn `-1` màu/lượt, cứ đủ `4` lượt tha về Công thức + `+4` màu. |
| Oyster | `oyster` | Common / Rare | Có xác suất đẻ Ngọc trai mỗi lượt hoặc khi bị phá. | **`S33 Con Sò Ngọc Lam`** có `25%` nhả Trắng/Xanh mỗi lượt; bị tẩy vỡ rơi `+1 Ngọc Lam`. |
| Light Bulb / Wildcard | `light_bulb`, `wildcard` | Common / Uncommon | Đèn nhân đôi ngọc kề bên (5 lần); Wildcard sao chép giá trị cao nhất. | **`S22 Đèn Bàn Họa Sĩ`** soi nhân `×2` Mẫu màu kề (5 lần); **`S21 Hộp Bút Chì Màu`** lấy màu tạm & trả thưởng linh hoạt. |
| Removal Capsule / Piñata | `removal_capsule`, `pinata` | Uncommon | Cho token gỡ quân / vỡ tung đồ ngọt khi bị phá. | **`S27 Cục Tẩy Bút Chì`** tẩy 1 Symbol thừa ở ô kề để nhận màu; **`S25 Túi Vải Đựng Màu`** bung `+3` màu khi bị khui. |
| Beastmaster / Witch / Sun | `beastmaster`, `witch`, `sun` | Rare / Very Rare | Nhân đôi nhóm Thú, nhóm Phép/Người, hoặc toàn bộ ô xung quanh. | **`S34 Sáo Gọi Thú`** (`×2` thú), **`S35 Đũa Phép Tô Màu`** (`×2` họa cụ & phép), **`S36 Lăng Kính Pha Lê`** (`×2` toàn bộ 8 ô kề). |
| Five-Sided Die / Void Stone | `five_sided_die`, `void_stone` | Common / Uncommon | Đổ ngẫu nhiên 1–5; Void Stone ăn theo ô trống xung quanh. | **`S40 Xúc Xắc Sắc Màu`** đổ `1–3` màu; **`S41 Tờ Giấy Trắng`** thưởng theo từng ô trống kề bên. |

Nguồn tra cứu hiệu ứng. [Bảng Symbol gốc](https://luck-be-a-landlord.fandom.com/wiki/Symbols) · [Key](https://minmax.wiki/luck-be-a-landlord/key) · [Seed](https://minmax.wiki/luck-be-a-landlord/seed) · [Rain](https://luck-be-a-landlord.fandom.com/wiki/Rain) · [Lucky Capsule](https://minmax.wiki/luck-be-a-landlord/lucky-capsule)

### Item gốc và cơ chế tương ứng trong concept

| Item gốc | ID LBAL | Bậc hoặc nhóm gốc | Cách hoạt động trong LBAL | Đối chiếu với concept màu sắc |
|---|---|---|---|---|
| Black Pepper | `black_pepper` | Common | Thưởng Coin mỗi khi có Symbol bị phá / rời deck. | R12 Bàn Thấm Màu thưởng +2 màu cơ bản ít nhất mỗi khi có bất kỳ Symbol nào rời deck/biến đổi. |
| Cardboard Box | `cardboard_box` | Uncommon | Cấp token gỡ Symbol theo mốc số lượt quay. | R01 Kẹp Sổ Thuế cấp quyền gỡ Symbol sau mỗi kỳ nộp đủ thuế. |
| Rusty Gear | `rusty_gear` | Uncommon | Nhân đôi giá trị khi có cụm 3 Symbol giống nhau nối kề. | R02 Khăn Hứng Mực nhân đôi (`×2`) sản lượng cụm 3 Mẫu giống nhau nối kề (hoặc thưởng +2 khi đủ bộ Đỏ–Vàng–Xanh). |
| X-ray Machine | `x_ray_machine` | Uncommon | Mở khóa kết quả hiếm hơn khi khai thác. | R18 Tủ Bản Dự Trữ cho chủ động đặt mua công thức đủ điều kiện theo giá shop. |
| Swapping Device | `swapping_device` | Rare | Hoán đổi vị trí hai Symbol trên bàn mỗi lượt quay. | R10 Thước Đảo Ô đổi chỗ hai ô bất kỳ trên lưới 1 lần mỗi lượt quay trả phí. |
| Telescope | `telescope` | Very Rare | Theo chu kỳ, cho toàn bộ Symbol trên bàn được tính là kề nhau. | R24 Vòm Kính Màu: một lần mỗi kỳ thuế, kích hoạt để **toàn bộ 20 ô trên lưới tính là kề nhau** trong đúng 1 lượt quay. |
| X-ray Machine Essence | `x_ray_machine_essence` | Essence | Tự tiêu hao để đổi lượt bốc kết quả cao cấp. | S23 Cặp Sách Đi Học kích hoạt đổi lượt chọn Symbol + đảm bảo độ hiếm UnCommon+. |

Nguồn tra cứu hiệu ứng. [Bảng Item gốc](https://luck-be-a-landlord.fandom.com/wiki/Items) · [Removal Tokens và Cardboard Box](https://luck-be-a-landlord.fandom.com/wiki/Removal_Tokens) · [Rusty Gear](https://luck-be-a-landlord.fandom.com/wiki/Rusty_Gear) · [X-ray Machine](https://minmax.wiki/luck-be-a-landlord/x-ray-machine) · [Swapping Device](https://minmax.wiki/luck-be-a-landlord/swapping-device) · [Telescope](https://minmax.wiki/luck-be-a-landlord/telescope) · [Ore và X-ray Machine Essence](https://luck-be-a-landlord.fandom.com/wiki/Ore)

---

## Bảng Chỉnh Sửa Toàn Diện theo Phản Hồi & Chuẩn LBAL

| Điểm phản hồi cần sửa | Bản trước đó | Bản mới đã chốt |
|---|---|---|
| **1. Mẫu Đen (`S04`) & Mẫu Trắng (`S05`)** | Trả `0` Đen / `0` Trắng → dễ bị bí quay đầu run nếu quái rơi ít. | **`S04` trả `+1 Đen`** và **`S05` trả `+1 Trắng`** (vẫn giữ thêm hiệu ứng phụ giảm giáp / tạo khiên tường khi kề Mẫu có sắc), cân bằng bằng phí quay tăng dần `1+1, 2+2, 3+3…` và thuế 6 kỳ `3 → 18`. |
| **2. Thiếu ID tham chiếu LBAL & tên đồ vật khô khan (`S13–S43`)** | Nhiều ô `ID LBAL` để trống `—`, tên trừu tượng khó nhớ (*Tem Khô, Thợ Bồi Mẫu, Thợ Chằng Tường, Sổ Kiểm Kê, Máy Ép Hai Nhịp…*). | **Làm lại toàn bộ `S13–S43`** bằng đồ vật đời thường, họa cụ, túi/cặp, Bay & Xẻng, Chìa khóa, Sổ phác họa, Đũa phép, Lọ sữa, Cục xà phòng và dàn thú cổ tích (**Mèo, Chó, Cá vàng, Ong, Chim ác là, Con sò**) — **100% có ID LBAL thật đối ứng**. |
| **3. Chuỗi combo tương tác tự nhiên** | `Tem Khô` biến thành màu nghe gượng ép. | Đổi thành các cặp đời thường cực dễ hiểu: **Hạt Hoa + Xô Nước → Hoa Màu + Ong**; **Xà Phòng → Bong Bóng + Cá Vàng**; **Mèo + Lọ Sữa**; **Bay & Xẻng + Đen/Trắng → Trát Tường**; **Chìa Khóa + Hộp Màu/Rương Sơn**; **Chó + Họa sĩ/Thợ xây**. |
| **4. Mẫu màu bậc cao (`S06–S12`) & Relic (`R01–R28`)** | `S06–S12` trả `0`, micro-buff `1 lần/wave` quá yếu, `R24` không giống `Telescope`. | `S06–S12` nhân `×2` Mẫu thành phần kề bên; nâng hiệu ứng lên toàn wave; `R24` thành đúng chuẩn `Telescope`; thêm `R25–R28` cho Nghiên cứu, Builder, Gộp trụ & Nhà quân. |

---

## Vòng quay và nhịp mở khóa

- **Deck đầu run** gồm **7 quân gốc** (`1 Họa sĩ S13`, `1 Thợ xây S37` và `1 Mẫu` cho mỗi màu cơ bản `Đỏ, Vàng, Xanh da trời, Đen, Trắng`) **cộng thêm `2 × Symbol Trụ Common`** (không gắn cứng loại trụ nào, tổng **9 quân**) để Thợ xây có khả năng đứng kề `≥2` Symbol Trụ ngay từ đầu run. Năm mẫu cơ bản (`S01–S05`) đều trả `+1` đơn vị màu tương ứng khi xuất hiện; Đen và Trắng nhận thêm từ quái bị hạ, dùng để quay, đóng thuế và xây dựng.
- **Máy 4×5 (hiển thị đầy đủ màu sắc)** rút tối đa 20 quân cờ theo bản sao trong deck. Deck ít hơn 20 để lại ô trống; deck có thể lớn hơn 20. Chỉ Symbol xuất hiện được xét hiệu ứng của lượt đó. Ô kề mặc định gồm cả đường chéo (8 hướng).
- Người chơi **chỉ quay, phối màu và tô màu trong pha Chuẩn bị (`PREP`)** trước wave. Sau mỗi lượt quay, chọn **1 trong 3 Symbol khác loại hoặc bỏ qua**. Khi hết nguyên liệu quay, vẫn có thể vào wave tiếp (`1× / 2×`).
- Sau wave 5, 10, 15, 20, 25 (mỗi 5 wave trong 30 wave), xử lý thuế Đen và Trắng rồi cho chọn **1 trong tối đa 3 Relic chưa sở hữu** hoặc bỏ qua, sau đó **mở Shop**. Shop có **1 ô bán công thức hợp lệ**, **1–2 thẻ Trụ/Nhà giới hạn** (van xả chống xui), và dịch vụ gỡ/đổi Symbol. Cho phép vào shop kể cả khi ghi nợ thuế. Mỗi Relic chỉ sở hữu một bản trong run và nằm ngoài lưới.
- Phí quay đề xuất cho playtest là **1 Đen + 1 Trắng cho lượt đầu trong mỗi giai đoạn chuẩn bị**, sau đó **2 + 2**, **3 + 3** và tiếp tục tăng theo lượt. Hiển thị phí lượt sau và số Đen/Trắng phải nộp trong kỳ.

**Thưởng trụ từ máy quay & Thả thẻ Mô hình A.** Máy quay tạo thẻ Trụ/Nhà vào **Khay Dự Bị (`Bench`, mặc định 6 ô)** thông qua cặp **Thợ Xây (`S37`) kề `≥2` Symbol Trụ**, còn việc mở khóa Trụ/Nhà bậc cao đến từ **Nhà Nghiên Cứu (`S38`) kề Bản Vẽ (`S39`) đủ `3/3` lần**. Khi người chơi kéo thẻ Trụ từ Bench đặt vào ô trên bản đồ `12×12`, trụ tiêu hao tổ hợp màu xây trong kho (Mô hình A) để có sẵn hiệu ứng Chủ đạo vĩnh viễn và nhận thêm 1 Ô Tô Màu Phụ. Riêng **Ari** ở Tháp Thành Chủ tự nạp màu bậc cao nhất từ kết quả quay.

### Symbol trụ theo Bậc, Nhà Nghiên Cứu và Draft Thợ Xây

Symbol Trụ trên máy quay `4×5` **phân theo 4 bậc hiếm (`Symbol Trụ Common`, `Symbol Trụ UnCommon`, `Symbol Trụ Rare`, `Symbol Trụ Rainbow`)** chứ **không tách riêng 12 Symbol cho từng trụ lẻ**. Tương tự, Nhà Quân dùng **`Symbol Nhà UnCommon`** và **`Symbol Nhà Rare`**.

1. **Mở khóa Trụ/Nhà vào Pool & Mở bậc Symbol (`S38 Nhà Nghiên Cứu + S39 Bản Vẽ`):**
   - 5 Trụ Common (`T01–T05`) mở sẵn trong Pool Common ngay từ đầu run. Các Trụ bậc cao (`T06–T12`) và Nhà Quân (`B01–B06`) chỉ mở vào Pool khi đã khám phá đủ bộ màu tương ứng **VÀ** `Nhà Nghiên Cứu (S38)` kề `Bản Vẽ (S39)` đủ `3/3` lần.
   - Khi mở khóa xong trụ/nhà đầu tiên của một bậc mới (`UnCommon`, `Rare`, `Rainbow`), **Symbol Trụ/Nhà của bậc tương ứng** được đưa vào pool chọn sau lượt quay.
2. **Thợ Xây (`S37 · Builder`) — Kề `≥2` Symbol Trụ mở Draft 1/3 theo Tổ hợp Bậc:**
   - Khi máy dừng, **Thợ Xây chỉ kích hoạt khi đứng kề ít nhất 2 Symbol Trụ** trong 8 ô xung quanh (ngang – dọc – chéo) để mở ngay **Draft chọn 1 trong 3 thẻ Trụ ngẫu nhiên** vào Bench.
   - **Tỷ lệ bốc bậc hiếm cho từng ô trong 3 thẻ Draft phụ thuộc trực tiếp vào tổ hợp bậc của các Symbol Trụ đứng kề Thợ Xây:**
     - **`Common + Common`:** Ra 3 trụ ngẫu nhiên trong nhóm 5 trụ Common (`100% Common`).
     - **`UnCommon + Common`:** Ra 3 trụ có **tỷ lệ nhỏ ra trụ UnCommon đã mở** (`75% Common / 25% UnCommon` mỗi ô).
     - **`UnCommon + UnCommon`:** Tỷ lệ ra UnCommon cao (`40% Common / 60% UnCommon`).
     - **`Rare + Common`:** Có **tỷ lệ nhỏ ra trụ Rare đã mở** (`70% Common / 18% UnCommon / 12% Rare`); **`Rare + UnCommon`** (`35% C / 45% UC / 20% R`); **`Rare + Rare`** (`20% UC / 80% R`).
     - **`Rainbow + (Common / UnCommon / Rare / Rainbow)`:** Mở cơ hội ra `T12 · Tháp Lăng Kính` tăng dần theo cặp đi cùng (với Common `8%` Rainbow, với UnCommon `15%`, với Rare `30%`, với Rainbow `60%`).
   - *(Nếu có Relic `R26 Búa Chế Tác Vàng` kích hoạt chỉ với 1 Symbol Trụ đứng kề: 1 Common → `100% C`; 1 UnCommon → `50% C / 50% UC`; 1 Rare → `35% C / 35% UC / 30% R`; 1 Rainbow → `30% C / 30% UC / 25% R / 15% Rainbow`.)*
   - Quy tắc tương tự cho **Nhà Quân (`B01–B06`)**: kề `≥2` Symbol Nhà (`UnCommon / Rare`) mở Draft `1/3` thẻ Nhà ngẫu nhiên theo tỷ lệ cặp bậc.

### Deck chế tạo trụ

| Bộ đề xuất | Thành phần ngoài 9 quân mở màn | Thứ tự ưu tiên và điều kiện | Số quân mẫu |
|---|---|---|---:|
| **Giữ cổng nổ Cam** | 1 Thợ xây (`S37`), 1 Nhà nghiên cứu (`S38`), 1 Bản vẽ (`S39`), 1 Mẫu Cam (`S06`), **1 Symbol Trụ UnCommon** | Phối Cam từ Đỏ+Vàng; `S38 + S39` đủ 3/3 mở `T06 Pháo Cổng Cam`; ghép `Symbol Trụ UnCommon` + `Common` cạnh Thợ xây để săn thẻ `T06`. | 14 |
| **Săn quái cướp** | 1 Thợ xây (`S37`), 1 Chó Săn Dấu (`S17`), 1 Mẫu Xanh lá (`S07`), 1 Chú Ong (`S32`), **1 Symbol Nhà UnCommon** | Dùng Chó Săn kề Mẫu Xanh da trời & nhân vật đầu run; mở `T07 Tháp Gai Xanh` & `B02 Nhà Cung` khóa đầu ra Quái cướp. | 14 |
| **Vườn hoa & Đũa phép** | 1 Hạt Hoa Màu (`S20`), 1 Xô Nước (`S24`), 1 Đũa Phép (`S35`), 1 Cá Vàng (`S30`), 1 Cục Xà Phòng (`S26`) | Tưới Hạt thành Hoa, dùng Ong & Xô nhân `×2` màu; dùng Đũa Phép nhân sản lượng cho Họa Sĩ kiếm công thức Rare/Rainbow. | 14 |

Chi tiết nâng sao `0★ → ★3` và tỷ lệ roll skill của 6 Nhà Quân xem tại [Đặc tả 12 Trụ, Gộp Trụ & 6 Nhà Quân](Color_Tower_Merge_And_Barracks_Spec.md). [Ari & Nami và 6 Nhà Quân](Color_Gameplay_Design.md#ari--nami-phòng-tuyến-và-6-nhà-quân)

### Tỷ trọng chọn đề xuất

| Kỳ thuế đã qua | Common | UnCommon | rare | Rainbown |
|---:|---:|---:|---:|---:|
| 0 | 82% | 18% | 0% | 0% |
| 1 | 70% | 25% | 5% | 0% |
| 2 | 58% | 32% | 9% | 1% |
| 3 trở lên | 48% | 36% | 14% | 2% |

- Mẫu Common xuất hiện từ đầu. Sau lần khám phá một màu phối mới, dành một ô ở lần chọn Symbol tiếp theo cho Mẫu màu phối vừa mở (có thể bỏ qua để giữ deck gọn).

## Luật Họa sĩ và trình tự giải lượt

1. Rút quân cờ lên lưới. Áp dụng đổi chỗ / ghim / toàn bàn từ Relic (`R09, R10, R17, R24`).
2. Mỗi Họa sĩ (`S13`) xét các mẫu thật và mẫu tạm đúng trong 8 ô kề (hoặc toàn lưới nếu kích hoạt `R24 Vòm Kính Màu`). Nếu đủ nhiều công thức, chọn một ứng viên theo trọng số **UnCommon 5, rare 2, Rainbown 1** rồi thử rơi (**70%, 45%, 25%**, cộng dồn buff tối đa +20 điểm và chặn ở 95%).
3. Riêng Lăng kính, Họa sĩ tìm đủ Mẫu Nâu đất, Ngọc lam và Magenta; khi rơi bản công thức sẽ bốc ngẫu nhiên 1 màu Common/UnCommon làm nguyên liệu thứ tư cố định trên bản đó.
4. Giải các cặp nghề & cộng hưởng: **Nhà Nghiên Cứu (`S38`) + Bản Vẽ (`S39`)**, **Thợ Xây (`S37`) + Symbol Trụ/Nhà**, **Hạt Hoa (`S20`) + Xô Nước (`S24`)**, rồi tính trả màu và nhân hệ số (`S06–S12`, `S14`, `S22`, `S32`, `S34`, `S35`, `S36`, `S40`, `S41`).
5. Xử lý tiêu thụ / mở khóa / biến đổi: `Chìa Khóa (S15)` mở hòm/cặp/rương (`S16, S23, S43`), `Cục Tẩy (S27)` gỡ quân thừa, `Mèo (S42)` uống `Lọ Sữa (S31)`, `Cá Vàng (S30)` đớp `Bong Bóng (S26)`, `Sổ Phác Họa (S19)` & `Chim Ác Là (S29)` đếm nhịp.
6. Ghi nhận các hỗ trợ chiến đấu cho wave tới, đưa Công thức vào kho, thả thẻ vào `Bench` và mở lượt chọn Symbol.

**Quy ước danh mục.** Mẫu thật là 12 Symbol màu `S01–S12`. Hoa Màu nở từ `S20` và Bong Bóng tạo từ `S26` là **token xuất hiện trong deck/bàn** mang màu sắc tương ứng. Màu ít nhất là màu có số lượng thấp nhất trong nhóm `Đỏ, Vàng, Xanh da trời` lúc bắt đầu giải lượt (đồng hạng theo thứ tự `Đỏ → Vàng → Xanh da trời`). Một kỳ là khối `5 wave`.

---

## Danh mục 43 Symbol (100% Có ID LBAL Đối Chiếu)

### 12 Symbol màu (`S01–S12`)

Các mẫu cơ bản `S01–S05` đều trả `+1` đơn vị màu tương ứng (**gồm cả `+1 Đen` và `+1 Trắng`**). Các mẫu bậc cao `S06–S12` đóng vai trò **bộ nhân `×2`** cho các Mẫu thành phần đứng kề, đồng thời cường hóa trụ cùng màu.

| ID | ID tham chiếu LBAL | Symbol | Tên tiếng Anh | Bậc | Sản lượng & Hiệu ứng kề (Đã cập nhật) | Combo Họa sĩ chính |
|---|---|---|---|---|---|---|
| **S01** | `coin` | Mẫu Đỏ | Red Swatch | Common | **`+1 Đỏ`**. | Họa sĩ xét Cam (với Vàng) hoặc Tím (với Xanh da trời). |
| **S02** | `coin` | Mẫu Vàng | Yellow Swatch | Common | **`+1 Vàng`**. | Họa sĩ xét Cam (với Đỏ) hoặc Xanh lá (với Xanh da trời). |
| **S03** | `coin` | Mẫu Xanh da trời | Sky Blue Swatch | Common | **`+1 Xanh da trời`**. | Họa sĩ xét Xanh lá, Tím hoặc Ngọc lam. |
| **S04** | `coin` | Mẫu Đen | Black Swatch | Common | **`+1 Đen`**. Nếu kề ít nhất 1 Mẫu có sắc (`S01–S03`): trụ chủ đạo Đen / Nâu đất gây giảm thêm `5%` giáp trong wave tới. | Họa sĩ xét Nâu đất với Cam. |
| **S05** | `coin` | Mẫu Trắng | White Swatch | Common | **`+1 Trắng`**. Nếu kề ít nhất 1 Mẫu có sắc (`S01–S03`): tường thành nhận khiên bằng `5%` HP tối đa đầu wave tới. | Trợ lực cho Bay & Xẻng, Chổi Lăn Sơn & phòng thủ. |
| **S06** | `farmer` | Mẫu Cam | Orange Swatch | UnCommon | **Nhân đôi (`×2`) lượng màu trả ra của Mẫu Đỏ & Mẫu Vàng kề bên** trong lượt đó; cộng thêm `+10%` sát thương nổ cho trụ Cam wave tới. | Họa sĩ xét Nâu đất (với Đen) hoặc Magenta (với Tím). |
| **S07** | `farmer` | Mẫu Xanh lá | Green Swatch | UnCommon | **Nhân đôi (`×2`) lượng màu trả ra của Mẫu Vàng & Mẫu Xanh da trời kề bên**; vùng cây Xanh lá wave tới tồn tại lâu hơn `+1.5s`. | Họa sĩ xét Ngọc lam với Xanh da trời. |
| **S08** | `farmer` | Mẫu Tím | Purple Swatch | UnCommon | **Nhân đôi (`×2`) lượng màu trả ra của Mẫu Xanh da trời & Mẫu Đỏ kề bên**; trụ Tím wave tới tăng `+1` mục tiêu sét lan. | Họa sĩ xét Magenta với Cam. |
| **S09** | `sun` | Mẫu Nâu đất | Earth Brown Swatch | rare | **Nhân đôi (`×2`) mọi Mẫu Đỏ, Vàng & Cam kề bên**; giúp trụ Nâu đất đầu wave tới tăng `20%` thời lượng phá giáp. | Một trong 3 mẫu cố định cho Lăng kính. |
| **S10** | `sun` | Mẫu Ngọc lam | Turquoise Swatch | rare | **Nhân đôi (`×2`) mọi Mẫu Vàng, Xanh da trời & Xanh lá kề bên**; trụ Ngọc lam wave tới đóng băng lâu hơn `+0.6s`. | Một trong 3 mẫu cố định cho Lăng kính. |
| **S11** | `sun` | Mẫu Magenta | Magenta Swatch | rare | **Nhân đôi (`×2`) mọi Mẫu Đỏ, Xanh da trời & Tím kề bên**; cầu điện Magenta nổ rộng hơn `+15%`. | Một trong 3 mẫu cố định cho Lăng kính. |
| **S12** | `void_creature` / `sun` | Mẫu Lăng kính | Prism Swatch | Rainbown | **Tặng `+1` đơn vị của màu ít nhất (Đỏ/Vàng/Xanh) cho mỗi Mẫu rare kề bên**; kết hợp với `Lăng Kính Pha Lê (S36)` tăng sức mạnh trụ Lăng Kính. | Kết hợp với `Lăng Kính Pha Lê (S36)`. |

### 31 Symbol Đồ vật Quen thuộc, Họa cụ, Túi/Cặp & Thú Cổ tích (`S13–S43`)

| ID | ID tham chiếu LBAL | Symbol | Tên tiếng Anh | Bậc | Nhóm | Hiệu ứng khi xuất hiện (Trực quan & Chuẩn LBAL) |
|---|---|---|---|---|---|---|
| **S13** | `chef` *(Core)* | **Họa Sĩ** | Painter | Common | Nghề nghiệp | Xét mẫu màu ở 8 ô kề và thực hiện tối đa 1 lần thử rơi **Công thức màu** theo luật Họa sĩ. |
| **S14** | `farmer` | **Bảng Pha Màu** | Color Palette | Common | Họa cụ | Kề `≥2` Mẫu cơ bản khác màu trả **`+1` màu ít nhất** mỗi cặp (tối đa `+2`), đồng thời giúp `Họa Sĩ (S13)` kề bên cộng `+8` điểm phần trăm tỷ lệ rơi công thức. |
| **S15** | `key` | **Chìa Khóa Hộp Màu** | Paintbox Key | Common | Đồ vật | Mở khóa ngay `Hộp Màu Khóa (S16)`, `Cặp Sách (S23)` hoặc `Rương Sơn Cổ (S43)` ở ô kề rồi rời bàn, kích nổ toàn bộ phần thưởng bên trong. |
| **S16** | `lockbox` | **Hộp Màu Khóa** | Locked Paintbox | Common | Hộp / Túi | Tự trả `+1` màu cơ bản mỗi 2 lượt. Khi được `Chìa Khóa (S15)` hoặc `Đũa Phép (S35)` mở sẽ vỡ ra trả **`+4` màu cơ bản ít nhất**, rồi rời deck. |
| **S17** | `dog`, `bounty_hunter` | **Chó Săn Dấu** | Hound Dog | Common | Thú cổ tích | Kề nhân vật người (`Họa sĩ, Thợ xây, Nhà nghiên cứu`) trả **`+1` màu cơ bản**; kề Mẫu Xanh da trời đánh dấu toàn bộ **Quái Cướp Màu** wave tới (`+15%` sát thương nhận). |
| **S18** | `miner` | **Bay & Xẻng Thợ Hồ** | Trowel & Shovel | Common | Dụng cụ | Kề Mẫu Trắng hoặc Đen sẽ trát vá hồi **`10%` HP cho đoạn tường yếu nhất** và giúp 4 tường giảm `12%` sát thương trong `15s` đầu wave tới; kề `Hộp Màu (S16)` có `25%` tự cạy mở. |
| **S19** | `present` | **Sổ Phác Họa** | Sketchbook | Common | Sổ / Sách | Mỗi lần kề `Hộp Bút Chì Màu (S21)`, `Họa Sĩ (S13)` hoặc `Nhà Nghiên Cứu (S38)` ghi thêm 1 trang (`0/3`). Đủ `3/3` tặng **1 Reroll Draft miễn phí + `+2` màu ít nhất** rồi lật sang tập mới (`0/3`). |
| **S20** | `seed` → `flower` | **Hạt Hoa Màu** | Color Seed | Common | Cây / Hoa | Kề `Xô Nước Rửa Cọ (S24)` (nở ngay lập tức) hoặc kề Mẫu Đỏ/Vàng/Xanh đủ 2 lượt sẽ **nở thành Hoa Màu** cùng sắc (trả `+2` màu đó mỗi lượt và làm mẫu màu cho Họa sĩ). |
| **S21** | `wildcard` | **Hộp Bút Chì Màu** | Crayon Box | UnCommon | Họa cụ | Trước khi quay, người chơi chọn 1 màu Common đã mở cho Hộp; khi lên bàn Hộp trả `+1` màu đó (nếu là Đỏ/Vàng/Xanh), tính là mẫu tạm cho Họa sĩ và ghi 1 trang cho `Sổ Phác Họa (S19)`. |
| **S22** | `light_bulb` | **Đèn Bàn Họa Sĩ** | Studio Lamp | UnCommon | Đồ vật | Soi sáng nhân **`×2` sản lượng** cho các Mẫu màu kề bên & cộng `+12` điểm phần trăm tỷ lệ rơi công thức cho `Họa Sĩ (S13)` kề bên; tự cháy bóng rời deck sau `5` lần kích hoạt. |
| **S23** | `reroll_capsule` | **Cặp Sách Đi Học** | School Satchel | UnCommon | Hộp / Túi | Xuất hiện đủ 3 lượt hoặc được `Chìa Khóa (S15)` mở sẽ tặng **1 Reroll Draft + đảm bảo 1 ô UnCommon trở lên + `+1` Đen hoặc Trắng**, rồi rời deck. |
| **S24** | `rain` | **Xô Nước Rửa Cọ** | Water Bucket | UnCommon | Đồ vật | (1) Tưới `Hạt Hoa Màu (S20)` nở ngay lập tức; (2) Nhân **`×2` sản lượng** cho `Hoa Màu` kề bên; (3) Giúp `Họa Sĩ (S13)` kề bên `+10%` tỷ lệ rơi công thức & kích hoạt `Cá Vàng (S30)`. |
| **S25** | `pinata` | **Túi Vải Đựng Màu** | Paint Pouch | UnCommon | Hộp / Túi | Kề bất kỳ Mẫu thật nào giúp **Nhà Thu Gom** nhận `+25%` tốc chạy suốt wave tới. Nếu bị `Cục Tẩy (S27)` hoặc `Chìa Khóa (S15)` khui ra sẽ bung **`+3` màu cơ bản ngẫu nhiên** rồi rời deck. |
| **S26** | `bar_of_soap` → `bubble` | **Cục Xà Phòng Màu** | Color Soap Bar | UnCommon | Đồ vật | Mỗi lượt tạo 1 **Bong Bóng Màu (`bubble`)** ở ô trống kề bên (tồn tại 3 lượt, trả `+1` màu/lượt), đồng thời tăng **`+20%` bán kính nổ Cam** suốt wave tới. Tự tan sau `3` lượt. |
| **S27** | `removal_capsule`, `diver` | **Cục Tẩy Bút Chì** | Pencil Eraser | UnCommon | Họa cụ | Khi kề Symbol thừa hoặc `Túi Vải (S25)` / `Con Sò (S33)`, cho phép **tẩy bỏ 1 quân kề bên khỏi deck** để nhận ngay **`+2` màu ít nhất** (giữ deck tinh gọn). |
| **S28** | `chef` | **Chổi Lăn Sơn** | Paint Roller | UnCommon | Họa cụ | Kề Mẫu Trắng & Đỏ tạo **vùng sơn làm chậm `20%` trước cổng suốt wave tới**; kề Mẫu UnCommon (`Cam/Xanh lá/Tím`) lăn thêm `+1` màu cơ bản thành phần. |
| **S29** | `magpie` | **Chim Ác Là Tham Màu** | Ink Magpie | UnCommon | Thú cổ tích | Ăn `-1` màu cơ bản mỗi lượt (nếu kho có), nhưng cứ **đủ 4 lượt** tha về **1 Công thức UnCommon/Rare + `+4` màu ít nhất**! |
| **S30** | `goldfish` | **Cá Vàng Trong Chậu** | Goldfish | Common | Thú cổ tích | Trả `+1` Xanh da trời khi kề `Xô Nước (S24)`. Nếu kề **Bong Bóng Màu** (sinh từ `S26`), Cá đớp vỡ Bong Bóng trả ngay **`+3` màu cơ bản ít nhất** và làm chậm mọi **Quái Cướp Màu** `25%` ở wave tới. |
| **S31** | `milk` | **Lọ Sữa Tươi** | Milk Bottle | Common | Đồ vật | Trả `+1` màu cơ bản ít nhất (hoặc `+1 Trắng` khi kề `Bảng Pha Màu S14`). Là thức uống ưa thích để `Mèo Nếm Mực (S42)` uống và tăng sức mạnh vĩnh viễn. |
| **S32** | `bee` | **Chú Ong Thợ Màu** | Paint Bee | UnCommon | Thú cổ tích | Kề `Hoa Màu` (nở từ `S20`) hoặc Mẫu Vàng/Xanh lá sẽ hút mật nhân **`×2` sản lượng** ô đó, đồng thời giúp trụ Xanh lá/Ngọc lam & `B02 Nhà Cung` ưu tiên bắn Quái Cướp Màu (`+15%` sát thương). |
| **S33** | `oyster` | **Con Sò Ngọc Lam** | Turquoise Oyster | rare | Thú cổ tích | Mỗi lượt có `25%` nhả `+1 Trắng` hoặc `+1 Xanh da trời`; khi bị `Cục Tẩy (S27)` gỡ khỏi deck chắc chắn rơi **`+1 Ngọc Lam`**. Kề Mẫu Ngọc lam giúp trụ Ngọc lam đóng băng lâu hơn `+25%` suốt wave tới. |
| **S34** | `beastmaster` | **Sáo Gọi Thú Cổ Tích** | Beast Flute | rare | Đồ vật | Nhân **`×2` sản lượng màu** cho toàn bộ thú cổ tích kề bên (`Chó S17, Chim Ác Là S29, Cá Vàng S30, Ong S32, Con Sò S33, Mèo S42`) và tăng `+20%` tốc đánh cho kỵ binh `B03 Nhà Ngựa` ở wave tới. |
| **S35** | `witch` | **Đũa Phép Tô Màu** | Magic Wand | rare | Phép thuật | Nhân **`×2` sản lượng** cho `Họa Sĩ (S13)`, `Bảng Pha Màu (S14)`, `Cục Tẩy (S27)` và `Mèo (S42)` kề bên; cộng `+15%` tỷ lệ rơi công thức Rare/Rainbow, tự mở `Hộp/Rương` kề bên và tăng `+25%` tầm lan sét Tím/Magenta suốt wave tới. |
| **S36** | `sun`, `magic_key` | **Lăng Kính Pha Lê** | Crystal Prism | Rainbown | Phép thuật | Nhân **`×2` toàn bộ 8 ô xung quanh** (mọi Mẫu màu & Thú cưng) và giúp mọi Trụ Lăng Kính (`T12`) & Tam Sắc (`T12b`) ở wave tới tăng `+25%` bán kính & `+15%` tốc đánh. |
| **S37** | `miner` *(Core)* | **Thợ Xây** | Builder | Common | Nghề nghiệp | Có sẵn 1 bản trong deck đầu. Khi đứng kề **≥2 Symbol Trụ theo bậc (`Common / UnCommon / Rare / Rainbow`)**, mở Draft **1/3 thẻ Trụ ngẫu nhiên** vào Bench với tỷ lệ bậc hiếm phụ thuộc cặp Symbol đứng kề *(tương tự cho Symbol Nhà)*. Cũng có thể đập mở `Rương Sơn Cổ (S43)`. |
| **S38** | `rarity_capsule` *(Core)* | **Nhà Nghiên Cứu** | Researcher | UnCommon | Nghề nghiệp | Mỗi lần kề `Bản Vẽ Công Trình (S39)` tích `+1/3` tiến độ nghiên cứu. Đủ `3/3` mở khóa 1 Trụ/Nhà bậc cao đã đủ bộ màu vào pool draft và mở khóa Symbol Trụ/Nhà bậc đó. |
| **S39** | `time_capsule` *(Core)* | **Bản Vẽ Công Trình** | Blueprint | Common | Sổ / Sách | Lưu tiến độ nghiên cứu `0/3 → 3/3` khi kề `Nhà Nghiên Cứu (S38)`. Không biến mất sau khi hoàn thành, tiếp tục dùng cho công trình kế tiếp. |
| **S40** | `five_sided_die` | **Xúc Xắc Sắc Màu** | Color Die | Common | Đồ vật | Đổ ngẫu nhiên trả `1`, `2` hoặc `3` đơn vị **màu cơ bản ngẫu nhiên (Đỏ/Vàng/Xanh)**. Nếu đổ ra `3`, cộng thêm `+1` **Đen hoặc Trắng** (mỗi wave tối đa `+1` từ Xúc xắc). |
| **S41** | `void_stone` | **Tờ Giấy Trắng** | Blank Paper | UnCommon | Sổ / Sách | Với mỗi **ô trống** ở 8 ô xung quanh trên lưới `4×5`, trả **`+1` màu cơ bản ít nhất** (tối đa `+3`/lượt). Cực mạnh cho lối chơi giữ deck gọn dưới 14 quân. |
| **S42** | `cat` | **Mèo Nếm Mực** | Ink Cat | rare | Thú cổ tích | Uống `Lọ Sữa Tươi (S31)` ở ô kề để **tăng vĩnh viễn `+1` màu cơ bản trả về** mỗi lần Mèo xuất hiện và tăng `+10%` sát thương cho **Nami** trong wave tới. |
| **S43** | `safe`, `treasure_chest` | **Rương Sơn Cổ** | Vintage Paint Chest | rare | Hộp / Túi | Bình thường trả `0`. Nếu được `Chìa Khóa (S15)`, `Thợ Xây (S37)` hoặc `Đũa Phép (S35)` mở ra, vỡ trả **`+2` đơn vị của 1 màu UnCommon đã khám phá** (hoặc rơi **1 Công thức Rare**) rồi rời deck. |

---

## Danh mục 28 Item / Relic (Đã hiệu chỉnh LBAL)

Relic nằm ngoài lưới (trong Tab `🎒 Item` không giới hạn ô) và có hiệu lực từ khi nhận. Hiệu ứng chiến đấu ghi “mỗi wave” làm mới khi bắt đầu wave; hiệu ứng theo kỳ làm mới khi mở kỳ kế tiếp.

| ID | ID tham chiếu LBAL | Relic | Tên tiếng Anh | Bậc | Điều kiện và hiệu ứng (Đã hiệu chỉnh) |
|---|---|---|---|---|---|
| **R01** | `cardboard_box` | Kẹp Sổ Thuế | Tax Ledger Clip | Common | Sau mỗi kỳ nộp đủ thuế, cho **1 quyền gỡ Symbol** khỏi deck (tích lũy được). Gỡ trong pha `PREP` tại Tab `🃏 Symbol`. |
| **R02** | `rusty_gear` | Khăn Hứng Mực | Ink Catchcloth | Common | Cụm **3 Mẫu màu giống nhau nối kề** (cùng màu cơ bản) nhân đôi (`×2`) sản lượng; hoặc nếu cả Mẫu Đỏ, Vàng và Xanh cùng hiện, thưởng `+2` màu ít nhất. |
| **R03** | — | Kính Đọc Bản In | Proofing Lens | Common | **Mọi lần thử rơi công thức** của Họa sĩ được cộng thêm `+8` điểm phần trăm (chặn tối đa 95%). |
| **R04** | — | Mành Chắn Mực | Inkshield Curtain | Common | Trong `15s` đầu mỗi wave, **4 đoạn tường nhận ít hơn `15%` sát thương**. |
| **R05** | — | Dây Đeo Túi | Satchel Strap | Common | **Nhà Thu Gom** luôn có thêm `+1` người thu gom chạy song song và tốc chạy nhặt màu tăng `+15%`. |
| **R06** | — | Ngăn Bản Nháp | Draft Drawer | Common | Sau khi bỏ qua `3` lượt chọn Symbol, lượt chọn kế tiếp có **4 lựa chọn thay vì 3** (đảm bảo ít nhất 1 UnCommon trở lên). |
| **R07** | — | Bản Đồ Vệt Chân | Footprint Map | Common | Toàn bộ **Quái Cướp Màu** khi vừa xuất hiện bị lộ vệt sáng và chịu thêm `+10%` sát thương trong `10s`. |
| **R08** | — | Ống Bảo Quản Mẫu | Swatch Case | Common | Ở lượt chọn Symbol đầu tiên mỗi kỳ, dành 1 ô cho **Họa sĩ (`S13`)** hoặc **Nhà Nghiên Cứu (`S38`)** nếu deck có ít hơn 2 bản. |
| **R09** | — | Ghim Mép Giấy | Paper Pin | UnCommon | Sau một lượt quay, có thể **ghim cố định 1 Symbol** trên lưới cho lượt quay kế tiếp (tối đa 1 lần dùng mỗi pha `PREP`). |
| **R10** | `swapping_device` | Thước Đảo Ô | Grid Ruler | UnCommon | Trước khi tính thưởng ở **mỗi lượt quay trả phí**, được đổi chỗ hai ô bất kỳ trên lưới `4×5` một lần (kể cả đổi với ô trống). |
| **R11** | — | Sổ Pha Giở | Unfinished Mixbook | UnCommon | Khi **phối màu thất bại**, hoàn trả lại **50% nguyên liệu màu** (làm tròn xuống) và cộng `+15%` tỷ lệ thành công cho lần phối kế tiếp. |
| **R12** | `black_pepper` | Bàn Thấm Màu | Blotting Board | UnCommon | Mỗi khi có bất kỳ Symbol nào **rời deck hoặc biến đổi** (`Hộp Màu, Cặp Sách, Túi Vải, Cục Xà Phòng, Hạt Hoa nở, Con Sò bị tẩy, Rương Sơn Cổ`), cộng ngay `+2` đơn vị màu ít nhất. |
| **R13** | — | Hộp Bản Kẽm | Plate Box | UnCommon | Một lần mỗi wave `PREP`, nếu quay có Họa sĩ nhưng thiếu tổ hợp công thức, tự động tặng 1 lần **Reroll** lượt chọn Symbol miễn phí. |
| **R14** | — | **Cọ Dự Phòng của Ari** | Ari's Twin Brush | UnCommon | **Ari** tại Tháp Thành Chủ tự nạp **2 Mẫu màu bậc cao nhất** xuất hiện trên lưới trong pha `PREP` (thay vì 1), cho phép đòn bắn của Thành mang song hiệu ứng màu. |
| **R15** | — | Đai Giữ Mảnh Thành | Salvage Harness | UnCommon | Khi bất kỳ công trình nào bị phá, số đơn vị màu rơi lại tăng thêm `+1` (tối đa bằng 100% chi phí đã đầu tư) để Nhà Thu Gom thu hồi. |
| **R16** | — | **Đôi Ủng Của Nami** | Nami's Ink Boots | UnCommon | **Nami** tăng `+25%` tốc chạy & `+15%` tốc đánh; mỗi lần Nami hạ gục **Quái Cướp Màu**, rơi thêm `+1 Đen hoặc +1 Trắng` (tối đa 3/wave). |
| **R17** | — | Hộp Kính Sắp Mẫu | Swatch Sorter | rare | Một lần mỗi wave `PREP`, sau khi thấy lưới, có thể đổi 1 ô Mẫu thật trên lưới lấy 1 Mẫu thật khác đã khám phá còn đang nằm trong deck chưa xuất hiện. |
| **R18** | `x_ray_machine` | Tủ Bản Dự Trữ | Backup Pattern Cabinet | rare | Mỗi kỳ sau thuế, thêm 1 ô đặt mua riêng tại **Shop** để chọn mua đích danh bất kỳ **Công thức màu** nào đã đủ màu đầu vào cố định. |
| **R19** | — | **Khay Gỗ Khổng Lồ** | Master Bench Tray | rare | Mở rộng **Khay Dự Bị (`Bench`) từ 6 lên 8 ô**. Mọi thẻ Trụ/Nhà nằm chờ trên Bench ít nhất 1 wave được **giảm `1` đơn vị màu cơ bản** khi dựng. |
| **R20** | — | Cầu Bào Giáp | Armorbreaker Bridge | rare | Mọi quái đang mang hiệu ứng giảm giáp (từ `Đen` hoặc `Nâu đất`) nhận thêm **`+18%` sát thương** từ tất cả Trụ và Ari/Nami. |
| **R21** | — | Trục Dẫn Sét | Lightning Spindle | rare | Cầu điện do quái chết dưới hiệu ứng `Tím` hoặc `Magenta` bay nhanh hơn `25%`, sinh **`9` cầu điện** thay vì `7` và tăng `+15%` sát thương cầu. |
| **R22** | — | Lịch Trực Thu Hồi | Salvage Roster | rare | Nhà Thu Gom tự ưu tiên nhặt màu bậc cao nhất trước (`Rainbow → Rare → UnCommon → Common`) và được miễn nhiễm `50%` làm chậm khi đang ôm màu về. |
| **R23** | — | Dấu Niêm Tường | Wall Seal | rare | Mỗi lần Nhà Thu Gom mang thành công màu về kho, đoạn tường thấp máu nhất tự nhận **khiên bằng `12%` HP tối đa** trong `8s` (hồi chiêu `6s`). |
| **R24** | `telescope` | **Vòm Kính Màu** *(Chuẩn Telescope)* | Prismatic Canopy | Rainbown | Một lần mỗi kỳ thuế (bấm kích hoạt ở Tab `🎰 Spin`), **toàn bộ 20 ô trên lưới `4×5` đều được tính là kề nhau** trong đúng 1 lượt quay *(mọi Họa sĩ, Thợ xây, Nhà nghiên cứu, Họa cụ & Thú cưng đều tương tác toàn bàn)*. |
| **R25** | — | **Kính Lúp Nghiên Cứu** | Research Magnifier | UnCommon | Mỗi lần `Nhà Nghiên Cứu (S38)` kề `Bản Vẽ (S39)` tích **`+2/3`** tiến độ thay vì `+1/3`; khi mở khóa thành công công trình mới, tặng thẳng **1 thẻ công trình đó vào Bench**. |
| **R26** | — | **Búa Chế Tác Vàng** | Master Builder's Mallet | rare | `Thợ Xây (S37)` chỉ cần kề **`1` Symbol Trụ/Nhà đã mở khóa** là đã kích hoạt Draft `1/3`; nếu vẫn kề **`≥2` Symbol**, mở Draft **`1/4` với tỷ lệ cao hơn hẳn cho Trụ UnCommon/Rare**. |
| **R27** | — | **Bảng Pha Trụ Song Sắc** | Fusion Palette | rare | Mỗi lần **Gộp Trụ trên sân**, hoàn trả ngay **`1` đơn vị màu ngẫu nhiên** trong vốn đầu tư về kho (mà không làm giảm giá trị màu rơi của trụ mới) và tăng hiệu lực **Cộng hưởng (`Resonance`)** từ `+15%` lên **`+25%`**. |
| **R28** | — | **Huy Hiệu Giáo Đường** | Barracks Crest | UnCommon | Khi **6 Nhà Quân (`B01–B06`)** nâng sao `★1 → ★3`, tỷ lệ roll mở Skill tăng thêm **`+20%`** *(ví dụ `75% → 95%`, `65% → 85%`, `55% → 75%`)* và tặng **1 lần Reroll Skill miễn phí** mỗi kỳ thuế. |

---

## Các hướng xây deck và ví dụ

| Hướng | Hạt giống từ đầu run | Mở rộng | Quyết định chính |
|---|---|---|---|
| **Vườn Hoa & Họa Cụ** | Họa sĩ (`S13`), Bảng Pha Màu (`S14`), Hạt Hoa (`S20`) | Xô Nước (`S24`), Chú Ong (`S32`), Đèn Bàn (`S22`), Đũa Phép (`S35`) | Nở hoa nhanh bằng Xô Nước rồi dùng Ong & Mẫu `×2` tạo nguồn màu khổng lồ cho phối đồ. |
| **Mèo Sữa & Xà Phòng** | Cục Xà Phòng (`S26`), Cá Vàng (`S30`), Lọ Sữa (`S31`) | Mèo Nếm Mực (`S42`), Sáo Gọi Thú (`S34`), Bàn Thấm Màu (`R12`) | Nuôi Mèo uống Sữa tăng chỉ số vĩnh viễn + Cá Vàng đớp Bong Bóng vừa kiếm màu vừa làm chậm Quái cướp. |
| **Kho Báu & Deck Gọn** | Hộp Màu Khóa (`S16`), Chìa Khóa (`S15`), Tờ Giấy Trắng (`S41`) | Cục Tẩy (`S27`), Rương Sơn Cổ (`S43`), Chim Ác Là (`S29`), Kẹp Sổ Thuế (`R01`) | Khui hòm/rương lấy jackpot rồi dùng Cục Tẩy giữ deck `<14` quân cho `S41 Tờ Giấy Trắng`. |
| **Nghiên Cứu & Đúc Trụ** | 2 Thợ Xây (`S37`), Nhà Nghiên Cứu (`S38`), Bản Vẽ (`S39`) | Bay & Xẻng (`S18`), Kính Lúp (`R25`), Búa Vàng (`R26`), Khay Gỗ (`R19`) | Mở khóa nhanh `T06–T12`, dùng Bay & Xẻng giữ tường và gom thẻ vào Bench để gộp Trụ Tam Sắc / Lăng Kính. |
| **Lăng Kính Toàn Bàn** | Họa sĩ (`S13`), 3 mẫu chuỗi rare, Sổ Phác Họa (`S19`) | Lăng Kính Pha Lê (`S36`), Vòm Kính Màu (`R24`), Tủ Bản (`R18`) | Bật `R24` đúng lượt quay then chốt để Họa sĩ gom đủ bộ 3 Rare rơi công thức Lăng kính. |

## Hướng hình cho từng nhóm

Tất cả icon Symbol, Relic và Thẻ Công trình dùng chung chuẩn **Zine nét mực đen trên giấy trắng + tô chì màu/sáp màu** (đồng bộ với `mockups/color_storybook/`). Mẫu màu dùng vệt chì màu dễ đọc; các Symbol `S13–S43` vẽ đúng hình ảnh **đồ vật quen thuộc (Bảng pha màu, Chìa khóa, Hộp màu, Bay & Xẻng, Sổ phác họa, Xô nước, Cục tẩy, Chổi lăn sơn, Lọ sữa, Cục xà phòng, Sáo, Đũa phép, Xúc xắc)** và **thú cổ tích (Mèo, Chó, Cá vàng, Ong, Chim ác là, Con sò)** khớp nét mực của bảng nhân vật đã duyệt.

## Phạm vi playtest và kiểm tra

- **Bộ bật thử đầu:** `S01–S11, S13–S26, S30–S32, S37–S42` và `R01–R06, R09–R11, R14, R16, R18, R19, R24–R28`. Danh mục đầy đủ gồm **43 Symbol được đánh số** và **28 Relic**.
- **Kiểm tra cân bằng kinh tế Đen/Trắng mới:** Đo lượng `+1 Đen / +1 Trắng` từ `S04 / S05` cộng với phần thưởng quái so với phí quay tăng dần (`1+1, 2+2, 3+3…`) và biểu thuế 6 kỳ (`3 → 18`) để bảo đảm người chơi vẫn phải cân nhắc giữ sắc đóng thuế chứ không quay vô hạn.
- **Kiểm tra combo LBAL:** Test tương tác `Hạt Hoa + Xô Nước → Hoa + Ong`, `Xà Phòng → Bong Bóng + Cá Vàng`, `Mèo + Lọ Sữa`, `Chìa Khóa + Hộp Màu/Rương Sơn Cổ`, `Cục Tẩy + Túi Vải/Con Sò`, `Sáo Gọi Thú`, `Đũa Phép` và `R24 Vòm Kính Màu` (20 ô kề nhau).
