# Thiết kế gameplay màu sắc — Ari & Nami và Trang Sách Mất Màu

> Tài liệu hệ thống cốt lõi cho phiên bản **Storybook Color Defense**, đi kèm [Đặc tả 12 Trụ, Tổ hợp Gộp Trụ & 6 Nhà Quân](Color_Tower_Merge_And_Barracks_Spec.md) và [Thiết kế máy quay màu sắc · Symbol và Relic](Color_Gameplay_Symbols_And_Relics.md).

## Cốt truyện và Khung hình Trang Sách (30 Wave)

- **Bối cảnh:** Hai chị em **Ari** và **Nami** bị cuốn vào cuốn truyện cổ tích bị hút cạn sắc màu. Mỗi **trang sách là một thế giới (1 Run độc lập gồm 30 Wave · 6 kỳ thuế 5 wave)**.
- **Tương phản Đen–Trắng vs Đầy Màu Sắc:**
  - Toàn bộ nền chiến trường trang sách và đội quân quái vật đều vẽ bằng **nét mực Đen–Trắng** suốt 30 wave (chỉ các hiệu ứng chiến đấu mang màu như vùng cây xanh, rừng băng, sét tím hay vụ nổ cam mới loang màu tạm thời trên trang giấy).
  - Ngược lại, **Thành trì của Ari & Nami** (4 đoạn tường, Tháp Thành Chủ, 12 Trụ, 6 Nhà Quân) và **Máy Gamble 4×5 bên trái** luôn hiển thị **đầy đủ màu sắc rực rỡ**.
- **Kết thúc Trang Sách:** Quét sạch Boss **Wave 30** sẽ kích hoạt hoạt cảnh **tô màu bừng sáng toàn bộ trang sách**, khôi phục nguyên trạng đầy đủ màu sắc cho trang truyện và mở khóa trang sách kế tiếp (mỗi trang mới bắt đầu 1 Run mới).
- **Khung UI:** Toàn màn hình được bọc trong khung **quyển sách cổ tích mở đôi** (cắt giấy nổi khối 3D), chia tỉ lệ **35% Trang Trái / 65% Trang Phải**.

## Bố cục Giao diện UX/UI Chi tiết

### Trang Trái (35% — Máy Spin `4×5` & 5 Tab Bookmark bên dưới)
- **Khối Máy Quay `4×5`:** Nằm ở phần trên trang trái, có cần gạt 3D, nút `SPIN` nổi khối và hiển thị phí quay (`1+1`, `2+2`, `3+3`...). Khi dừng quay, hỗ trợ thao tác Relic trên lưới (`Ghim R09`, `Đảo ô R10`, `Đổi mẫu R17`, `Vòm kính R24`).
- **Cụm 5 Tab Bookmark ngay dưới Máy Quay:**
  1. `🎰 Spin`: Màn hình chính của máy quay `4×5`, chọn 1/3 Symbol sau lượt quay và log kết quả combo của Họa sĩ / Nhà Nghiên Cứu / Thợ Xây.
  2. `🎨 Mix`: Kho **Công thức Phối màu** đang sở hữu — hiển thị nguyên liệu yêu cầu, tỷ lệ thành công, lượng đầu ra và nút bấm Phối ngay trong pha `PREP` (có chấm thông báo khi đủ màu phối).
  3. `🃏 Symbol`: Thư viện **Deck Symbol** hiện có trong run — người chơi kiểm tra đầy đủ số lượng bản sao, tiến độ `Blueprint 0/3`, combo của từng Symbol và thực hiện **Gỡ Symbol** (khi có quyền từ `R01` hoặc Shop).
  4. `🎒 Item`: Khoang chứa **Relic không giới hạn ô**, hiển thị trạng thái kích hoạt (sẵn sàng / đã dùng trong wave hoặc kỳ).
  5. `🏪 Shop`: Chỉ mở giao dịch sau mỗi kỳ thuế 5 wave (sau wave `5, 10, 15, 20, 25`) — bán 1 Công thức màu hợp lệ, 1–2 thẻ Trụ/Nhà giới hạn (van xả chống xui) và dịch vụ gỡ/đổi Symbol. Giữa kỳ, tab này hiển thị **Lịch Thuế 6 Kỳ**.

### Trang Phải (65% — Chiến trường 2.5D `15×15`, Bench Dự Bị & Khay Đáy)
- **Chiến trường Diorama 2.5D `15×15` (Thành trung tâm `5×5`, `gx, gy ∈ [5..9]`):** Nền trang sách & quái vật 100% Đen–Trắng đối lập với Thành Ari–Nami đầy màu chì/sáp ở tâm `5×5`, camera xoay bước `90°` + Zoom:
  - **Ô trung tâm `(7, 7)`:** Tháp Thành Chủ cầu vồng cao vút nằm gọn trong `1` ô của Ari.
  - **Khoảng sân trong `3×3` (`9` ô, `gx, gy ∈ [6..8]`):** Ô `(7, 7)` đặt Thành Chủ; 8 ô còn lại quanh sân gồm Nhà Thu Gom đặt tại `(6, 6)`, ô cổng tập kết tại `(7, 8)` và **6 ô Nhà Quân (`B1–B6`)** bố trí rời rạc tại `(6,7), (8,7), (6,8), (8,8), (7,6), (8,6)`.
  - **Vành đai tường thành `1` ô (`16` ô viền quanh `5×5`) & 8 Trụ trên tường:** Vành tường bao chiếm `1` ô bề rộng (`gx ∈ [5,9]` / `gy ∈ [5,9]`), gồm **4 trụ góc tường (`P1–P4`, L3)** tại `(5,5), (9,5), (9,9), (5,9)` và **4 trụ giữa tường (`P5–P8`, L1)** tại `(7,5), (9,7), (7,9), (5,7)`; vành đai `5` ô ngoài cùng gồm Kênh sông trũng (`gx=3` & `gy=11`), 2 cầu vòm đá (`(3,7)` & `(7,11)`) và 4 cao nguyên góc `3×3`.
- **Khay Dự Bị (`Bench` — mặc định `6` ô, mở lên `8` ô với Relic `R19`):**
  - Chứa các thẻ Trụ (`T01–T12`) và Nhà Quân (`B01–B06`) nhận từ Draft `1/3` của Thợ Xây (`S37`) hoặc mua ở Shop.
  - Hỗ trợ **3 thao tác trực tiếp**: (1) kéo thả vào ô đất trống trên sân để dựng (trả màu xây trong kho); (2) kéo thả đè thẳng lên trụ/nhà đang đứng trên sân để **Gộp Trụ / Nâng Sao Nhà Quân** kể cả khi ô đất đã kín; (3) kéo vào nút **Tái chế** để đổi thẻ thừa lấy `+1 Đen` hoặc `+1 Trắng`.
- **Merge Preview Tooltip:** Khi kéo một Trụ (từ Bench hoặc từ sân) rà qua Trụ khác trên bản đồ, UI hiện ngay hộp xem trước kết quả gộp (*Tên trụ mới / Song Sắc / Cộng hưởng / Tiến độ `2/3 → 3/3` Tam Sắc & Lăng Kính*) trước khi người chơi thả tay.
- **Khay Công cụ Đáy:** Nút **Cọ Tô Màu Phụ** (chọn màu trong kho → tô lên trụ), nút **Sửa Tường** (kèm cảnh báo `BREACH LOCK`), nút **Xoay `90°` / Zoom**, chuyển tốc độ **`1× / 2×`** và nút **`▶ START WAVE`**.

## Vòng lặp

- Máy quay bên trái giữ lưới 4×5 (hiển thị đầy đủ màu sắc), dùng deck Symbol và tương tác giữa các ô kề. Chiến trường thủ thành nằm bên phải trên trang sách Đen–Trắng. Bộ Symbol và Relic được thiết kế lại theo nền kinh tế màu; loại bỏ hoàn toàn Vàng/Gỗ/Đá/Mana/SpecMats, Ngọc thuộc tính và 3 Quốc gia của Concept B.
- **Nhịp pha Chuẩn bị (`PREP`) vs Chiến đấu (`COMBAT`):** Người chơi chỉ quay máy, phối màu, đặt công trình, tô màu phụ và gộp trụ trong **pha Chuẩn bị (`PREP`)** trước mỗi wave. Khi vào wave (`COMBAT`), chiến trường chạy thời gian thực với nút tốc độ `1× / 2×`. Họ có sẵn nguyên liệu cho ít nhất một lượt quay đầu run; khi thiếu sắc để quay vẫn có thể bắt đầu wave bằng phòng tuyến hiện có.
- **Thuế & Shop mỗi 5 wave:** Thu thuế bằng Đen và Trắng ngay khi kết thúc mỗi kỳ 5 wave (6 kỳ trong 30 wave). Mức thuế được hiển thị từ đầu kỳ; nếu thiếu, phần nợ tính bằng đúng sắc đang thiếu, thua sau **3 kỳ nợ liên tiếp**. **Shop** mở sau khi xử lý xong kỳ thuế (sau wave 5, 10, 15, 20, 25), bán 1 Công thức màu hợp lệ, 1–2 thẻ Trụ/Nhà giới hạn (van xả chống xui) và dịch vụ gỡ/đổi Symbol.

## Màu và xây dựng

- Đỏ, Vàng, Xanh da trời, Đen và Trắng là năm tài nguyên cơ bản, đều thuộc bậc Common và được tính là đã khám phá từ đầu run. Năm mẫu cơ bản (`S01–S05`) đều trả `+1` đơn vị màu tương ứng khi lên máy quay (bao gồm **`+1 Đen`** từ `S04` và **`+1 Trắng`** từ `S05`). Ngoài ra, quái bị hạ cũng có thể rơi Đen, rơi Trắng hoặc không rơi gì vào thẳng kho. Hai sắc Đen/Trắng vừa dùng để trả phí quay (tăng dần mỗi lượt `1+1, 2+2, 3+3…`), vừa dùng đóng thuế 6 kỳ và xây một số công trình.
- Người chơi mua công thức ở shop hoặc nhận được công thức từ Symbol Họa sĩ trên máy quay. Ví dụ, khi Họa sĩ đứng gần Symbol Đỏ và Symbol Vàng trong cùng lượt quay, Họa sĩ có xác suất tạo công thức Cam. Trong giai đoạn chuẩn bị, người chơi chủ động chọn công thức và bỏ màu nguyên liệu vào một lần phối. Mỗi công thức có tỷ lệ thành công riêng, hiển thị cùng lượng nguyên liệu trước khi xác nhận. Cả hai kết quả đều tiêu hao công thức và toàn bộ màu nguyên liệu. Thành công trả về màu đầu ra. Thất bại không trả màu. Mỗi công thức có lượng đầu vào và đầu ra cố định. Màu đã phối có thể làm nguyên liệu cho công thức khác.
- Màu đã khám phá được ghi nhận đến hết run. Công trình tự mở khi người chơi đã khám phá đủ bộ màu yêu cầu. Ví dụ, công trình cần Đỏ, Cam, Trắng và Đen mở khi cả bốn màu đã được khám phá. Công trình cần thêm Tím vẫn khóa cho tới khi khám phá Tím. Xây công trình vẫn phải trả đủ lượng màu trong kho tại thời điểm xây.
- Mỗi màu gắn với một đặc tính gameplay nhất quán giữa các công trình sử dụng màu đó. Thiết kế đặc tính và danh sách công trình bắt đầu sau khi chốt bộ màu.
- Bảng màu hiện dùng bốn bậc Common → UnCommon → rare → Rainbown. Rainbown là bậc cao nhất và có đúng một màu. Độ hiếm của màu ảnh hưởng đến cơ hội tìm thấy công thức. Tỷ lệ phối thành công được chỉnh riêng theo công thức.

## Bảng định lượng phối màu

Bộ màu có 12 màu. Năm màu Common gồm Đỏ, Vàng, Xanh da trời, Đen và Trắng, được tính là đã khám phá đầu run. Bảy màu còn lại có công thức trong bảng. Magenta thuộc bậc rare và phối Cam với Tím theo ảnh tham chiếu.

Định lượng và xác suất dưới đây đã chốt cho bản playtest đầu tiên. Mỗi hàng tính cho một lần phối bằng một bản công thức. Hao hụt khi thành công bằng số đơn vị nguyên liệu đã bỏ vào trừ số đơn vị đầu ra, chia cho tổng số đơn vị nguyên liệu. Phần trăm này cố định theo công thức. Phối thất bại làm mất 100% nguyên liệu. Cả hai kết quả đều tiêu hao bản công thức.

| Bậc | Màu đầu ra | Nguyên liệu mỗi lần | Số đơn vị nhận khi thành công | Hao hụt khi thành công | Xác suất thành công |
|---|---|---|---:|---:|---:|
| UnCommon | Cam | 2 Đỏ + 2 Vàng | 3 | 1/4 · 25% | 90% |
| UnCommon | Xanh lá | 2 Vàng + 2 Xanh da trời | 3 | 1/4 · 25% | 90% |
| UnCommon | Tím | 2 Xanh da trời + 2 Đỏ | 3 | 1/4 · 25% | 90% |
| rare | Nâu đất | 2 Cam + 2 Đen | 2 | 2/4 · 50% | 80% |
| rare | Ngọc lam | 2 Xanh lá + 2 Xanh da trời | 2 | 2/4 · 50% | 80% |
| rare | Magenta | 2 Cam + 2 Tím | 2 | 2/4 · 50% | 75% |
| Rainbown | Lăng kính | 1 Nâu đất + 1 Ngọc lam + 1 Magenta + 1 màu Common hoặc UnCommon được bốc | 1 | 3/4 · 75% | 85% |

Rainbown có một màu duy nhất. Khi nhận một bản công thức Rainbown, game bốc một màu từ nhóm Common hoặc UnCommon làm nguyên liệu thứ tư. Ô nguyên liệu này hiện trên bản công thức, giữ cố định tới khi bản đó được dùng. Nhận một bản khác sẽ bốc lại, với khả năng trùng kết quả cũ. Ba nguyên liệu rare ở mọi bản là Nâu đất, Ngọc lam và Magenta.

## Đặc tính của 12 màu

Đặc tính của 12 màu đã chốt. Quy tắc màu chủ đạo và màu phụ, công trình mẫu và các chỉ số cân bằng vẫn là đề xuất cho bản thử.

### Cách một công trình dùng nhiều màu

- Một màu chủ đạo xác định cơ chế của công trình, cách người chơi đọc công trình trên bản đồ và hiệu ứng chính.
- Công trình có thể có một màu phụ cố định, thêm một hiệu ứng phụ xác định sẵn. Cả màu chủ đạo và màu phụ đều nằm trong bộ màu yêu cầu. Công trình đơn giản có thể chỉ có màu chủ đạo.
- Bộ màu yêu cầu vẫn dùng để mở công trình. Phí xây ghi số lượng cần trả của từng màu. Các màu còn lại trong phí xây dùng làm nguyên liệu.
- Công thức phối xác định cách kiếm màu. Màu đầu ra có đặc tính riêng trong bảng, với cơ chế lấy cảm hứng từ các màu thành phần.
- Màu chủ đạo là mảng màu lớn trên công trình. Màu phụ là một chi tiết nhỏ. Biểu tượng cạnh tên công trình cho biết cơ chế.

### Bảng đặc tính và màu pha

| Bậc | Màu | Màu pha | Đặc tính | Cơ chế |
|---|---|---|---|---|
| Common | Đỏ | Màu cơ bản | Sát thương thuần | Đòn trúng có xác suất chuyển thành sát thương thuần, trừ trực tiếp vào máu và bỏ qua giáp. |
| Common | Vàng | Màu cơ bản | Tăng tốc đánh tạm thời | Có xác suất tăng tốc đánh cho các trụ đồng minh trong vùng hỗ trợ trong một khoảng ngắn. |
| Common | Xanh da trời | Màu cơ bản | Giảm tốc đánh và tốc chạy | Đòn trúng có xác suất giảm đồng thời tốc đánh và tốc di chuyển của quái. |
| Common | Đen | Màu cơ bản | Giảm giáp | Đòn trúng có xác suất giảm giáp tạm thời của mục tiêu. |
| Common | Trắng | Màu cơ bản | Xuyên quái | Đạn có xác suất xuyên quái. Sau mỗi mục tiêu, sát thương còn lại giảm 30%. Tạm tính tối đa 3 mục tiêu, gồm mục tiêu đầu tiên. |
| UnCommon | Cam | Đỏ + Vàng | Nổ lan theo xác suất | Đòn trúng có xác suất phát nổ và gây sát thương cho quái quanh điểm nổ. |
| UnCommon | Xanh lá | Vàng + Xanh da trời | Vùng cây làm chậm và rút máu | Đòn trúng có xác suất tạo vùng cây xanh tồn tại trong một khoảng thời gian. Quái trong vùng bị giảm tốc chạy và chịu sát thương theo thời gian. |
| UnCommon | Tím | Xanh da trời + Đỏ | Sét lan và cầu điện | Đòn trúng có xác suất phóng sét lan sang các quái gần đó. Nếu quái chết khi còn mang hiệu ứng điện, nó thả 7 cầu điện. Mỗi cầu gây 30% sát thương của đòn kích sét. |
| rare | Nâu đất | Cam + Đen | Nổ lan giảm giáp | Đòn trúng có xác suất gây nổ lan. Quái trúng vụ nổ chịu sát thương và bị giảm giáp tạm thời. |
| rare | Ngọc lam | Xanh lá + Xanh da trời | Rừng làm chậm và đóng băng | Đòn trúng có xác suất tạo rừng cây xen màu Xanh lá và Ngọc lam. Quái trong vùng bị giảm tốc chạy, giảm tốc đánh và chịu sát thương theo thời gian. Khi rừng biến mất, quái còn đứng trong vùng bị đóng băng tạm thời. |
| rare | Magenta | Cam + Tím | Sét lan và cầu điện nổ lan | Giữ cơ chế kích sét và thả 7 cầu điện khi quái chết trong thời gian mang hiệu ứng. Mỗi cầu phát nổ tại điểm chạm, gây sát thương lan với 30% sát thương đòn kích sét làm mốc. |
| Rainbown | Lăng kính | Nâu đất + Ngọc lam + Magenta + 1 màu Common hoặc UnCommon ngẫu nhiên | Một hiệu ứng rare ngẫu nhiên mỗi đòn | Mỗi đòn đánh chắc chắn gây đúng một hiệu ứng được bốc ngẫu nhiên từ ba loại: nổ lan giảm giáp, rừng làm chậm và đóng băng khi tan, hoặc sét lan có cầu điện nổ. Nguyên liệu ngẫu nhiên thứ tư dùng để phối Lăng kính. |

Cách tính đề xuất cho đạn Trắng là giảm 30% trên sát thương còn lại sau mỗi lần xuyên. Nếu đạn chạm đủ ba mục tiêu thì hệ số lần lượt là 100%, 70% và 49%. Xác suất kích hoạt của các hiệu ứng dùng xác suất, trọng số bốc hiệu ứng của Lăng kính, mức giảm tốc hoặc giáp, tầm lan và thời lượng sẽ được cân riêng. Chỉ số chiến đấu độc lập với xác suất phối màu ở bảng định lượng.

### Danh mục 12 Trụ theo 12 Màu (Mô hình A)

Chốt sử dụng **12 thân Trụ chuyên dụng tương ứng 1–1 với 12 Màu** (`T01–T05` Common mở sẵn từ đầu run; `T06–T12` mở khóa dần qua khám phá màu + Nhà Nghiên Cứu `3/3`), cộng thêm trụ đặc biệt **`T12b · Tháp Tam Sắc`** tạo qua nghi thức gộp 3 trụ UnCommon trên sân.

Xem chi tiết thông số dựng, ma trận **Tổ hợp Gộp Trụ Đầy Đủ (cùng cấp, khác cấp, 2 màu, 3 màu)** và thứ tự ưu tiên tại [Đặc tả 12 Trụ, Gộp Trụ & 6 Nhà Quân](Color_Tower_Merge_And_Barracks_Spec.md).

| ID · Trụ | Bậc · Màu chủ đạo | Mở khóa | Chi phí dựng (Kho) | Kiểu đánh & đặc tính chính |
|---|---|---|---|---|
| **T01 · Tháp Mũi Tên Đỏ** | Common · Đỏ | Mở sẵn đầu run | `2 Đỏ` | Bắn đơn tầm xa, xác suất gây **sát thương thuần** xuyên giáp. |
| **T02 · Tháp Chuông Vàng** | Common · Vàng | Mở sẵn đầu run | `2 Vàng` | Bắn đơn, xác suất **tăng tốc đánh** cho trụ đồng minh xung quanh. |
| **T03 · Tháp Mưa Xanh** | Common · Xanh da trời | Mở sẵn đầu run | `2 Xanh da trời` | Đòn trúng có xác suất **giảm tốc chạy & tốc đánh** của quái. |
| **T04 · Tháp Mực Đen** | Common · Đen | Mở sẵn đầu run | `2 Đen` | Đạn mực có xác suất **giảm giáp tạm thời** mục tiêu. |
| **T05 · Tháp Bút Lông Trắng** | Common · Trắng | Mở sẵn đầu run | `2 Trắng` | Tên mảnh có xác suất **xuyên tối đa 3 quái** (`100% → 70% → 49%`). |
| **T06 · Pháo Cổng Cam** | UnCommon · Cam | Khám phá `Cam` + Nghiên cứu `3/3` | `2 Cam + 1 Đỏ` | Pháo ở cửa thành có xác suất **nổ lan AoE**. |
| **T07 · Tháp Gai Xanh** | UnCommon · Xanh lá | Khám phá `Xanh lá` + Nghiên cứu `3/3` | `2 Xanh lá + 1 Xanh` | Bắn hạt tạo **vùng cây làm chậm và rút máu (DoT)**. |
| **T08 · Tháp Lôi Tím** | UnCommon · Tím | Khám phá `Tím` + Nghiên cứu `3/3` | `2 Tím + 1 Đỏ` | Phóng **sét lan**, quái chết khi nhiễm điện thả **7 cầu điện** (`30%` sát thương). |
| **T09 · Pháo Phá Giáp Nâu** | Rare · Nâu đất | Khám phá `Nâu đất` + Nghiên cứu `3/3` | `2 Nâu đất + 1 Đen` | Pháo cối hậu tuyến **nổ lan giảm giáp cả cụm**. |
| **T10 · Tháp Băng Lâm** | Rare · Ngọc lam | Khám phá `Ngọc lam` + Nghiên cứu `3/3` | `2 Ngọc lam + 1 Xanh lá` | Tạo **rừng làm chậm kép + DoT**, đóng băng quái khi rừng tan. |
| **T11 · Tháp Cầu Điện Magenta** | Rare · Magenta | Khám phá `Magenta` + Nghiên cứu `3/3` | `2 Magenta + 1 Đen` | **Sét lan + thả 7 cầu điện nổ AoE** khi chạm mục tiêu. |
| **T12 · Tháp Lăng Kính** | Rainbow · Lăng kính | Khám phá `Lăng kính` + Nghiên cứu `3/3` *(hoặc gộp 3 Trụ Rare)* | `1 Lăng kính + 1 Đen + 1 Trắng` | Mỗi đòn **chắc chắn bốc đúng 1 hiệu ứng Rare** ngẫu nhiên. |

## Ari & Nami, Phòng tuyến và 6 Nhà Quân

- **2 Auto-Hero độc nhất (Ari & Nami):** Thay cho dàn 6 Hero cũ của Concept B:
  - **Ari (Hỗ trợ phép màu tầm xa):** Gắn với **Tháp Thành Chủ**. Ở pha `PREP`, Ari tự nạp **Mẫu màu bậc cao nhất** xuất hiện trên lưới (nạp `2` Mẫu nếu có Relic `R14`) để đòn bắn của Thành trong wave đó mang đúng đặc tính màu đó và tăng sát thương theo bậc màu (`Common < UnCommon < Rare < Rainbow`).
  - **Nami (Cận chiến cơ động):** Tự do tuần tra từ cổng thành ra tuyến trước, chủ động chặn đánh quái công thành và lao ra truy đuổi **Quái Cướp Màu**. Nami tự tăng cấp chỉ số sau mỗi kỳ thuế (`Wave 5, 10, 15, 20, 25`); nếu hết HP giữa wave sẽ ngất và tự hồi sinh sau `12s`, hết wave tự hồi đầy máu.
- **Tường Thành & Breach Repair Lock:** Giữ nguyên **4 đoạn Tường bao quanh Thành Chủ** và luật **Breach Repair Lock** (nếu tường vỡ `0 HP`, phải đẩy lùi/dọn sạch quái đứng trong lỗ hổng mới dựng lại được). Sửa tường ở pha `PREP` hoặc giữa trận tiêu hao **màu cơ bản / Đen–Trắng**.
- **Nhà Thu Gom có sẵn từ Wave 1:** Nằm sẵn trong nội thành ngay từ đầu run để cử người thu hồi màu rơi khi công trình bị phá.
- **6 Nhà Quân Nội Thành (`B01–B06`) & Nâng sao Roll Skill:**
  - Đặt vào ô nội thành bằng **click chọn ô trên bản đồ `12×12`** (kèm nút **Đặt nhanh** phụ trợ). Không cần nạp màu mỗi wave, tự điều quân đầu wave theo giới hạn lính.
  - Có thể nâng cấp **`0★ → ★1 → ★2 → ★3`** bằng cách **gộp thẻ/nhà trùng loại** hoặc **chi màu trực tiếp trong pha `PREP`**. Mỗi bậc sao mới tăng chỉ số quân và **roll xác suất mở thêm Skill** (`0★`: 0 skill; `★1`: cơ hội 1 skill; `★2`: cơ hội 2 skill; `★3`: cơ hội 3 skill). Chi tiết pool skill & tỷ lệ xem tại [Đặc tả 12 Trụ, Gộp Trụ & 6 Nhà Quân](Color_Tower_Merge_And_Barracks_Spec.md#4-danh-mục-6-nhà-quân-nội-thành-b01b06--hệ-thống-nâng-sao-0--1--2--3-roll-skill).

| ID · Nhà | Bậc | Bộ màu mở khóa | Vai trò chiến thuật |
|---|---|---|---|
| **B01 · Nhà Lính** *(Barracks)* | UnCommon | Đỏ, Cam | Lính khiên giữ trước cổng, chặn quái cận chiến cho trụ AoE dọn. |
| **B02 · Nhà Cung** *(Archery Range)* | UnCommon | Xanh da trời, Xanh lá | Cung thủ đứng sau tường, ưu tiên bắn **quái cướp màu** rồi mới sang quái công thành. |
| **B03 · Nhà Ngựa** *(Stable)* | UnCommon | Vàng, Tím | Kỵ binh lao ra đánh chặn **quái cướp đang mang màu**, rảnh thì giữ cổng. |
| **B04 · Nhà Thờ** *(Sanctuary)* | Rare | Ngọc lam, Trắng | Tu sĩ hồi máu định kỳ & ban khiên cho **Nami** cùng lính tuyến trước. |
| **B05 · Nhà Pháp Thuật** *(Arcane Hall)* | Rare | Magenta, Tím | Pháp sư màu bắn phép AoE từ nội thành, khuếch đại sát thương hiệu ứng màu. |
| **B06 · Nhà Cơ Giới / Nhà Xe** *(Siege Workshop)* | Rare | Nâu đất, Đen | Xe bọc thép hạng nặng chạy tuyến cổng, tông đẩy lùi cụm quái & phá giáp công thành. |

## Mở khóa Nghiên cứu, Chế tạo, Tô màu & Gộp Trụ (Mô hình A)

1. **Mở khóa công trình bậc cao (`S38 + S39`):** Khi đã khám phá đủ bộ màu của trụ/nhà bậc cao, mỗi lượt quay mà **Nhà Nghiên Cứu (`S38`)** đứng kề **Bản Vẽ (`S39`)** theo 8 hướng sẽ tích `+1/3` tiến độ nghiên cứu. Đủ `3/3` sẽ mở khóa công trình đó vào pool draft và mở khóa **Symbol Trụ/Nhà theo bậc tương ứng** (`UnCommon / Rare / Rainbow`).
2. **Đúc thẻ qua Thợ Xây (`S37`) & 4 bậc Symbol Trụ:** Các Symbol Trụ trên máy quay phân theo **4 bậc (`Symbol Trụ Common / UnCommon / Rare / Rainbow`)** chứ không phân từng trụ lẻ. Trong một lượt quay, **Thợ Xây (`S37`)** kích hoạt khi đứng kề **ít nhất 2 Symbol Trụ** (ngang – dọc – chéo) để mở ngay **Draft chọn 1 trong 3 thẻ Trụ ngẫu nhiên** thuộc pool đã mở. Tổ hợp bậc đứng kề quyết định tỷ lệ ra bậc cao (ví dụ: `Common + Common` ra `3` trụ Common; `UnCommon + Common` có tỷ lệ nhỏ ra trụ UnCommon; `Rare + Common` có tỷ lệ nhỏ ra trụ Rare; tương tự cho Rainbow và cặp bậc Nhà Quân).
3. **Đặt & Tô màu (Mô hình A):** Người chơi tự chọn ô trên bản đồ `12×12` (hoặc bấm Đặt nhanh) để dựng thẻ Trụ và **trả tổ hợp màu xây trong kho**, giúp trụ có ngay **hiệu ứng Chủ đạo vĩnh viễn**. Mỗi trụ còn có **1 Ô Tô Màu Phụ** cho phép dùng 1 đơn vị màu bất kỳ trong kho ở pha `PREP` để gắn thêm đặc tính phụ (tồn tại đến khi tô lại hoặc trụ vỡ).
4. **Kéo-thả Gộp Trụ trên sân (`12×12`):** Kéo 2 trụ trên sân gộp lại để **nâng sao `★1 → ★2 → ★3`** (cùng màu), **tiến hóa lên trụ bậc cao** (đúng cặp công thức 12 màu đã mở), **tạo Trụ Song Sắc / Cộng hưởng** (khác màu ngoài công thức), hoặc thực hiện **Nghi thức 3 màu** (`3 UnCommon → T12b Tháp Tam Sắc`; `3 Rare → T12 Tháp Lăng Kính`). Toàn bộ màu đã đầu tư và gộp được cộng dồn vào vốn màu của trụ mới.

## Công thành, Quái vật Đen–Trắng và Thu hồi màu

### Danh sách Quái vật Đen–Trắng (`E01–E06` & Boss 30 Wave)

Toàn bộ quái vật mang nét mực Đen–Trắng đồng bộ với bảng nhân vật tham chiếu:

| ID | Tên Quái | Vai trò & Hành vi trên 2.5D Diorama | Cách khắc chế gợi ý |
|---|---|---|---|
| **E01** | **Bọ Mực** *(Ink Bug)* | Bầy đàn tốc độ cao, máu thấp, áp sát tường theo số đông. | Pháo Cổng Cam (nổ lan), Tháp Gai Xanh lá. |
| **E02** | **Ếch Cầm Giáo** *(Frog Spearman)* | Bộ binh công thành tiêu chuẩn; dừng đánh đoạn tường chắn đường hoặc giao chiến với Lính Khiên/Nami. | B01 Nhà Lính chặn cổng + Trụ Đỏ/Cam dọn cụm. |
| **E03** | **Chim Đen Tập Kích** *(Ink Bird)* | Quái bay/cơ động vượt qua địa hình sông/vách đá, đánh thẳng vào trụ tuyến ngoài hoặc tường yếu. | Ari, Tháp Bút Lông Trắng, B02 Cung Thủ. |
| **E04** | **Mèo Đen Đọc Sách** *(Ink Cat Mage)* | Đánh xa phép mực từ ngoài tầm cổng, gây debuff làm chậm lính & bào mòn tường. | Pháo tầm xa Nâu đất, Tháp Lôi Tím, Nami lao ra cắt tuyến. |
| **E05** | **Hà Mã Giáp Nặng** *(Hippo Bruiser)* | Máu rất dày, giáp cao, chuyên húc vỡ tường tạo `BREACH`. | Đỏ (sát thương thuần), Đen / Nâu đất (phá giáp), B06 Xe Cơ Giới đẩy lùi khỏi lỗ hổng. |
| **E06** | **Quái Cướp Màu Đội Mũ Cao** *(Top-Hat Color Thief)* | Tốc độ cao; bỏ qua giao tranh để lao tới **nhặt màu rơi từ công trình vỡ** rồi chạy ra mép bản đồ tẩu thoát. | Nami, B02 Nhà Cung, B03 Kỵ Binh, Xanh da trời / Ngọc lam làm chậm & đóng băng. |
| **Boss** | **Mini-Boss Kỳ Thuế & Boss Wave 30** | Mini-Boss xuất hiện ở cuối mỗi kỳ (`Wave 5, 10, 15, 20, 25`) rơi thưởng Đen/Trắng lớn. **Wave 30 (Bạo Chúa Mực Đen)** là trùm cuối trang sách; đánh bại sẽ tô màu 100% trang sách. | Kết hợp Trụ Rare/Lăng Kính & Nhà Quân `★2–★3`. |

### Luật rơi màu & Thu hồi

- Khi công trình (Trụ hoặc Nhà Quân) bị phá, game bốc ngẫu nhiên số đơn vị màu còn lại rồi lấy ngẫu nhiên từng đơn vị từ `invested_colors` (vốn màu xây + màu gộp + màu tô phụ).
- **Nhà Thu Gom** (có sẵn từ Wave 1) cử người chạy ra nhặt màu rơi; nếu mang về nhà thành công trước khi `E06 Quái Cướp Màu` ôm chạy ra mép bản đồ, màu quay về kho.

## Biểu Thuế 6 Kỳ (30 Wave) & Ngân sách Khởi đầu Playtest

- **Ngân sách Khởi đầu Run:** **`4 Đen + 4 Trắng`** (đủ quay 1–2 lượt đầu `1+1`, `2+2`), cộng thêm **`2 Đỏ + 2 Vàng + 2 Xanh da trời`** (đủ dựng 1 Trụ Common đầu tiên ngay khi rút được thẻ hoặc giữ làm vốn phối Cam/Xanh lá/Tím).
- **Biểu Thuế Đen & Trắng cho 6 Kỳ (30 Wave):**

| Kỳ | Wave nộp thuế | Mức Thuế chuẩn Playtest | Ghi chú nhịp chiến dịch |
|---:|---:|---|---|
| **1** | Wave 5 | `3 Đen + 3 Trắng` | Kỳ làm quen; Mini-Boss 1 + mở Shop lần 1. |
| **2** | Wave 10 | `5 Đen + 5 Trắng` | Bắt đầu có UnCommon & Nhà Quân `★1`. |
| **3** | Wave 15 | `8 Đen + 8 Trắng` | Giai đoạn mở khóa công trình & Trụ Song Sắc. |
| **4** | Wave 20 | `11 Đen + 11 Trắng` | Áp lực `E05 Hà Mã` + `E06 Quái Cướp Màu` tăng mạnh. |
| **5** | Wave 25 | `15 Đen + 15 Trắng` | Chuẩn bị Rare / Nghi thức Tam Sắc & Lăng Kính. |
| **6** | Wave 30 | `18 Đen + 18 Trắng` | Nộp xong kỳ 6 (hoặc hoàn tất trước Boss Wave 30) → Chung kết Trang Sách. |

## Hướng hình ảnh (Đã chốt)

- **Phong cách gốc (Phương án B — Indie-Zine Nét Mực + Chì Màu / Sáp Màu):** Nền giấy trắng tinh nhiều khoảng thở, nét bút mực đen dày hơi run tay, mảng đặc đen tuyền kết hợp mắt tròn trắng ngộ nghĩnh, gạch sọc hatching thô mộc. Phần có màu dùng nét tô **chì màu / sáp màu hở vân giấy**, tạo cảm giác trang truyện đen trắng đang được tự tay tô màu lại.
- **UX/UI 3D Nổi Khối Cắt Giấy (Tactile Paper-Cut, không flat):** Khung quyển sách mở có độ dày trang, thẻ bookmark giấy xếp lớp, thanh HUD/nút `SPIN`/khay thao tác dưới đáy làm dạng thẻ bìa nổi khối vát cạnh có bóng đổ, hộp máy Gamble `4×5` nổi khối có hốc thẻ lún và cần gạt 3D vật lý.
- **Môi trường Chiến trường 2.5D Pop-Up (không flat):** Toàn bộ địa hình `12×12` xung quanh Thành giữ **100% Đen–Trắng nét mực**, dựng chiều sâu 2.5D rõ rệt gồm vách đá giật cấp có mặt đứng gạch hatching, lòng sông khoét sâu + cầu vòm 3D, cây/cột/đá cắt giấy đứng nổi đổ bóng định hướng; camera xoay bước `90°`.
- **Tương phản Thành trì & Nhân vật:** Thành Ari–Nami nằm trên nền cao 2.5D, tường thành dày 3D (hiển thị vết nứt vỡ khi Breach), 12 Trụ & 6 Nhà Quân đầy màu sắc chì/sáp; nhân vật, lính và quái dùng dáng cardstock cutout 2D chuẩn từ bảng nhân vật.
- **Kiến trúc dựng hình đã chốt (Hướng A → Tùy chọn nâng cấp Hướng B):**
  - **Hướng A (hiện tại — `2D_ILLUSTRATED` Storybook):** Toàn màn hình bọc trong khung sách mở 3D cắt giấy, UI minh họa nét mực (ruy-băng `WAVE`, 3 trái tim chì, 5 lọ mực, cuộn `TAX`), font chữ viết tay tiếng Việt, sân chiến đấu 2.5D vẽ mực có vách đất gạch hatching, sông khoét sâu & tường thành có lỗ châu mai đầy màu sắc, giữ nguyên 96 sprite cắt giấy.
  - **Tùy chọn nâng cấp tương lai (Hướng B — `3D_POPUP_DIORAMA`):** Toàn bộ lớp hiển thị sân đấu nằm cô lập trong `BattlefieldView` (`RENDER_MODE := "2D_ILLUSTRATED"`), tách biệt hoàn toàn với `MainUI`, `SlotEngine` và `BattleEngine`, để sau khi playtest gameplay có thể nâng riêng Trang Phải sang `SubViewport + Node3D + Sprite3D` bất cứ lúc nào mà không cần sửa UI hay logic game.
- Bộ ảnh chuẩn đã chốt tại `mockups/color_storybook/`:
  1. `style_zine_crayon_3dui_25d_full.jpg` — **Màn hình Gameplay tổng thể** *(UX/UI 3D nổi khối + Môi trường 2.5D pop-up)*.
  2. `style_zine_crayon_25d_battlefield_closeup.jpg` — **Cận cảnh Chiến trường 2.5D** *(vách đá, cầu 3D, tường vỡ, bóng đổ & khay thao tác 3D)*.
  3. `style_zine_character_tower_sheet.jpg` — **Bảng chuẩn Nhân vật, Trụ màu & Quái Đen–Trắng**.

## Đề xuất máy quay và Họa sĩ

Danh mục thiết kế đầy đủ gồm **43 Symbol được đánh số** (bổ sung `S38–S43`), các Symbol Trụ/Nhà mở theo màu và **28 Relic** nằm trong [Thiết kế máy quay màu sắc · Symbol và Relic](Color_Gameplay_Symbols_And_Relics.md).

### Deck khởi đầu

- Deck đầu gồm **7 quân gốc** (`1 Họa sĩ S13`, `1 Thợ xây S37` và `1 Mẫu` cho mỗi màu cơ bản: `Đỏ, Vàng, Xanh da trời, Đen, Trắng`) **cộng thêm `2 × Symbol Trụ Common`** (tổng **9 quân**, không gắn cứng tên trụ) để Thợ xây có khả năng đứng kề `≥2` Symbol Trụ ngay ở những lượt quay đầu tiên và bốc ngẫu nhiên 1 trong 3 trụ từ 5 trụ Common (`T01–T05`).
- Cả 5 Mẫu cơ bản (`S01–S05`) đều trả `+1` đơn vị màu tương ứng (bao gồm `+1 Đen` và `+1 Trắng`), kết hợp cùng Đen/Trắng rơi từ quái và vốn đầu run. Các Symbol màu phối bậc cao (`S06–S12`) vừa làm mẫu cho Họa sĩ vừa nhân `×2` sản lượng cho Mẫu thành phần kề bên; màu phối trong kho do dùng công thức tạo ra.

### Một lần quay

1. Sau khi dừng lưới 4×5, mỗi Họa sĩ đọc tối đa 8 ô xung quanh, gồm cả đường chéo. Họa sĩ cần thấy đủ loại màu để xét công thức. Mỗi loại chỉ cần một Symbol trên bàn. Số lượng trong bảng định lượng được kiểm tra khi dùng công thức trong giai đoạn chuẩn bị.
2. Nếu đủ điều kiện cho nhiều công thức, mỗi Họa sĩ chọn một công thức phù hợp rồi thực hiện một lần thử rơi. Mỗi Họa sĩ có thể tạo tối đa một bản công thức trong một lần quay. Các Symbol dùng làm mẫu vẫn trả phần thưởng thông thường của chúng và ở lại deck.
3. Riêng Lăng kính, Họa sĩ cần thấy đủ Nâu đất, Ngọc lam và Magenta. Khi rơi bản công thức, game bốc và ghi nguyên liệu thứ tư từ nhóm Common hoặc UnCommon.
4. Màn hình kết quả làm nổi các ô Họa sĩ đã dùng, rồi hiển thị bản công thức vào kho nếu thử rơi thành công. Người chơi xem nguyên liệu, tỷ lệ thành công và lượng đầu ra trước khi quyết định phối.

## Cần chốt (Thông số Playtest)

- Tinh chỉnh biểu thuế 6 kỳ (`3 → 18` Đen/Trắng) và tỷ lệ Đen/Trắng rơi từ `E01–E06` qua giả lập playtest.
- Tinh chỉnh định lượng/xác suất phối màu, giá Shop sau mỗi kỳ thuế và trọng số draft `1/3` Trụ theo độ hiếm màu.
- Kiểm tra tỷ lệ roll skill `75% / 65% / 55%` cho 6 Nhà Quân (`0★ → ★3`) và chỉ số sát thương/bán kính gộp của 12 Trụ qua ván playtest đầu tiên.
