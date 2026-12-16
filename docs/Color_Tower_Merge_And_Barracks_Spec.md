# Đặc tả 12 Trụ Màu, Tổ Hợp Gộp Trụ Đầy Đủ & 6 Nhà Quân Nội Thành

Tài liệu kỹ thuật chi tiết bổ trợ trực tiếp cho [Color_Gameplay_Design.md](Color_Gameplay_Design.md) và [Color_Gameplay_Symbols_And_Relics.md](Color_Gameplay_Symbols_And_Relics.md), chốt toàn bộ quy tắc **12 Trụ theo 12 Màu**, **Ma trận Tổ hợp Gộp Trụ Đầy Đủ (2 màu, 3 màu, cùng cấp, khác cấp, đa bước)** và **6 Nhà Quân Nội Thành nâng sao `0★ → ★3` roll skill**.

---

## 1. Danh mục 12 Trụ tương ứng 12 Màu (`T01–T12`)

Theo **Mô hình A**:
- **Mở khóa & Nhận thẻ:**
  - 5 Trụ Common (`T01–T05`) **mở khóa sẵn từ đầu run**.
  - 7 Trụ bậc cao (`T06–T12`) chỉ mở khóa vào pool draft khi người chơi **đã khám phá đủ màu yêu cầu** VÀ **Nhà Nghiên Cứu (`S38`) kề Bản Vẽ (`S39`) đủ `3/3` lần** (đồng thời mở khóa `Symbol Trụ UnCommon / Rare / Rainbow` tương ứng).
  - Trên máy quay `4×5`, Symbol Trụ được chia theo **4 bậc (`Common / UnCommon / Rare / Rainbow`)** chứ không phân biệt từng trụ lẻ. **Thợ Xây (`S37`)** phải đứng kề **ít nhất 2 Symbol Trụ** trong cùng lượt quay mới mở **Draft chọn 1 trong 3 thẻ Trụ ngẫu nhiên** vào **Khay Dự Bị (`Bench` — mặc định `6` ô, mở lên `8` ô với `R19`)**; tỷ lệ bốc ra trụ bậc cao phụ thuộc vào tổ hợp bậc kề bên (`Common+Common` → Common; `UnCommon+Common` → có xác suất thấp ra UnCommon; `Rare+Common` → có xác suất thấp ra Rare; tương tự cho Rainbow). Thẻ thừa có thể kéo vào nút Tái chế để đổi lấy `+1 Đen` hoặc `+1 Trắng`.
- **Xây dựng, Bench & Tô màu phụ:**
  - Đặt thẻ Trụ từ Bench lên ô chiến đấu trống trên bản đồ `12×12` sẽ **tiêu hao tổ hợp màu xây** trong kho để kích hoạt **đặc tính Chủ đạo vĩnh viễn**.
  - Người chơi cũng có thể **kéo thẻ Trụ/Nhà trực tiếp từ Bench thả đè lên Trụ/Nhà đang đứng trên sân** (vẫn trả phí màu dựng) để **Gộp Trụ hoặc Nâng Sao Nhà Quân** ngay cả khi sân đã kín ô.
  - Mỗi trụ có thêm **1 Ô Tô Màu Phụ**: ở pha Chuẩn bị (`PREP`), người chơi có thể lấy **1 đơn vị màu bất kỳ** trong kho để tô vào ô phụ (kích hoạt đặc tính phụ của màu đó; giữ vĩnh viễn cho tới khi tô đè màu khác hoặc trụ bị phá).
  - Toàn bộ màu đã đầu tư vào trụ (phí xây + màu gộp + màu tô phụ) được lưu trong `invested_colors`. Khi trụ bị phá, một phần ngẫu nhiên số màu này rơi ra đất để **Quái cướp màu** và **Nhà Thu Gom** tranh giành.

| ID | Bậc | Màu chủ đạo | Tên Trụ | Điều kiện mở khóa | Chi phí dựng (Kho) | Đặc tính Chủ đạo & Vai trò |
|---|---|---|---|---|---|---|
| **T01** | Common | **Đỏ** | **Tháp Mũi Tên Đỏ** *(Crimson Spire)* | Có sẵn đầu run | `2 Đỏ` | Bắn đơn tầm xa; xác suất gây **sát thương thuần** bỏ qua giáp. |
| **T02** | Common | **Vàng** | **Tháp Chuông Vàng** *(Sunbell Tower)* | Có sẵn đầu run | `2 Vàng` | Bắn đơn; xác suất **tăng tốc đánh tạm thời** cho các trụ đồng minh xung quanh. |
| **T03** | Common | **Xanh da trời** | **Tháp Mưa Xanh** *(Skyfall Tower)* | Có sẵn đầu run | `2 Xanh da trời` | Đòn trúng có xác suất **giảm tốc chạy và tốc đánh** của quái. |
| **T04** | Common | **Đen** | **Tháp Mực Đen** *(Inkwell Cannon)* | Có sẵn đầu run | `2 Đen` | Đạn mực; xác suất **giảm giáp tạm thời** của mục tiêu. |
| **T05** | Common | **Trắng** | **Tháp Bút Lông Trắng** *(Quill Ballista)* | Có sẵn đầu run | `2 Trắng` | Tên mảnh tốc độ cao; xác suất **xuyên tối đa 3 quái** (`100% → 70% → 49%`). |
| **T06** | UnCommon | **Cam** | **Pháo Cổng Cam** *(Gate Cannon)* | Khám phá `Cam` + Nghiên cứu `3/3` | `2 Cam + 1 Đỏ` | Pháo tầm trung; xác suất **nổ lan AoE** tại điểm chạm, dọn cụm quái áp cổng. |
| **T07** | UnCommon | **Xanh lá** | **Tháp Gai Xanh** *(Briar Tower)* | Khám phá `Xanh lá` + Nghiên cứu `3/3` | `2 Xanh lá + 1 Xanh da trời` | Bắn hạt giống; xác suất tạo **vùng cây xanh làm chậm & rút máu (DoT)**. |
| **T08** | UnCommon | **Tím** | **Tháp Lôi Tím** *(Arc Tower)* | Khám phá `Tím` + Nghiên cứu `3/3` | `2 Tím + 1 Đỏ` | Phóng sét lan; quái chết khi mang điện thả **7 cầu điện** (`30%` sát thương kích sét). |
| **T09** | Rare | **Nâu đất** | **Pháo Phá Giáp Nâu** *(Breach Mortar)* | Khám phá `Nâu đất` + Nghiên cứu `3/3` | `2 Nâu đất + 1 Đen` | Pháo cối hậu tuyến; xác suất **nổ lan diện rộng + giảm giáp cả cụm**. |
| **T10** | Rare | **Ngọc lam** | **Tháp Băng Lâm** *(Frostgrove Tower)* | Khám phá `Ngọc lam` + Nghiên cứu `3/3` | `2 Ngọc lam + 1 Xanh lá` | Tạo **rừng làm chậm kép + DoT**; khi rừng tan, quái còn trong vùng bị **đóng băng**. |
| **T11** | Rare | **Magenta** | **Tháp Cầu Điện Magenta** *(Orb Tower)* | Khám phá `Magenta` + Nghiên cứu `3/3` | `2 Magenta + 1 Đen` | Sét lan; quái chết khi nhiễm điện thả **7 cầu điện phát nổ AoE** khi chạm mục tiêu. |
| **T12** | Rainbow | **Lăng kính** | **Tháp Lăng Kính** *(Prism Tower)* | Khám phá `Lăng kính` + Nghiên cứu `3/3` *(hoặc gộp 3 Trụ Rare)* | `1 Lăng kính + 1 Đen + 1 Trắng` | Mỗi đòn **chắc chắn bốc 1 trong 3 hiệu ứng Rare** (*Nổ giảm giáp / Rừng băng / Sét cầu nổ*). |

> **Trụ đặc biệt không có thẻ trực tiếp — `T12b · Tháp Tam Sắc (Mini-Prism)`:** Chỉ sinh ra trên sân khi gộp đủ **3 Trụ UnCommon khác nhau (`Cam + Xanh lá + Tím`)**. Mỗi đòn đánh **chắc chắn bốc ngẫu nhiên 1 trong 3 hiệu ứng UnCommon** (*Nổ lan Cam / Vùng cây Xanh lá / Sét lan Tím*).

---

## 2. Kiến trúc Trạng thái Trụ & Thứ tự Ưu tiên Gộp (Deterministic Merge Priority)

Mỗi Trụ trên bản đồ `12×12` giữ cấu trúc trạng thái thống nhất:
- `primary_color`: Màu chủ đạo quyết định thân trụ (`T01–T12` hoặc `T12b`).
- `star_tier`: Cấp sao `★1 → ★2 → ★3` (tăng sát thương cơ bản, tốc đánh/tầm và xác suất kích hiệu ứng).
- `secondary_color`: Tối đa **1 Màu phụ** (đến từ Ô Tô Màu Phụ hoặc gộp trụ khác hệ ngoài công thức).
- `resonance_stacks`: Số tầng **Cộng hưởng cùng nhánh** (`0..2`) khi gộp màu cha/thành phần vào trụ bậc cao (mỗi tầng tăng `+15%` hiệu lực đặc tính chính — ví dụ tăng bán kính nổ, thời lượng làm chậm, hoặc số mục tiêu lan).
- `fusion_track`: Tiến độ nghi thức 3 màu đang dở trên trụ:
  - `NONE`
  - `TRI_UNCOMMON_2_OF_3` *(đã chứa 2/3 UnCommon: ví dụ `Cam + Xanh lá`, chờ `Tím`)*
  - `DUAL_RARE_2_OF_3` *(đã chứa 2/3 Rare: ví dụ `Nâu đất + Ngọc lam`, chờ `Magenta`)*
- `prism_catalyst`: Lưu **1 màu Common/UnCommon** đã từng gộp vào Trụ Rare (làm sẵn **Nguyên liệu thứ 4** cho công thức Lăng kính nếu trụ tiến lên `T12`).
- `invested_colors`: Tổng danh sách các đơn vị màu đã bỏ vào cả hai trụ trước khi gộp (cộng dồn nguyên vẹn, không làm thất thoát vốn màu khi trụ vỡ).

### Quy tắc xét Gộp khi kéo Trụ nguồn (`Source`) thả vào Trụ đích (`Target`)
Hệ thống kiểm tra theo **đúng thứ tự ưu tiên từ trên xuống dưới**. Khi người chơi kéo Trụ nguồn (từ trên sân `12×12` hoặc trực tiếp từ **Bench**) di chuột qua Trụ đích, UI hiển thị ngay **Merge Preview Tooltip** (tên trụ kết quả, Song Sắc / Cộng hưởng, tiến độ `2/3 → 3/3` Tam Sắc & Lăng Kính) trước khi thả tay:

1. **Cùng Màu Chủ đạo (`A + A`):**
   - Nâng cấp sao `★1 → ★2 → ★3` (trần `★3`; không gộp hai trụ đã `★3`).
   - Giữ lại `secondary_color` của `Target` (nếu `Target` chưa có màu phụ thì kế thừa màu phụ của `Source`), cộng dồn `resonance_stacks` (tối đa `2`) và `prism_catalyst`.
2. **Hoàn thành Nghi thức 3 Màu (`3-Color Ritual`):**
   - `Target` đang ở trạng thái `TRI_UNCOMMON_2_OF_3` + `Source` là UnCommon thứ 3 còn thiếu → Tiến hóa thành **`T12b · Tháp Tam Sắc`** *(chỉ số sao bằng `max(star_tier)` của hai trụ)*.
   - `Target` đang ở trạng thái `DUAL_RARE_2_OF_3` + `Source` là Rare thứ 3 còn thiếu → Tiến hóa thành **`T12 · Tháp Lăng Kính (Rainbow)`** *(nếu có `prism_catalyst` nạp sẵn, `T12` nhận thêm buff Khởi tạo +15% tỷ lệ/bán kính cho hiệu ứng cùng nhánh của chất xúc tác đó)*.
3. **Đúng Cặp Tiến Hóa Trong Bảng 12 Màu (khi Trụ Đích đã mở khóa):**
   - `Đỏ + Vàng` → `T06 · Pháo Cổng Cam`
   - `Vàng + Xanh da trời` → `T07 · Tháp Gai Xanh`
   - `Xanh da trời + Đỏ` → `T08 · Tháp Lôi Tím`
   - `Cam + Đen` → `T09 · Pháo Phá Giáp Nâu`
   - `Xanh lá + Xanh da trời` → `T10 · Tháp Băng Lâm (Ngọc lam)`
   - `Cam + Tím` → `T11 · Tháp Cầu Điện Magenta`
   - *Lưu ý:* Nếu trụ bậc cao tương ứng **chưa được mở khóa** (chưa xong Nghiên cứu `3/3` hoặc chưa khám phá màu), cặp này **không tiến hóa ngay** mà xử lý theo Luật #5 bên dưới (để không vượt mặt cơ chế Nhà Nghiên Cứu!).
   - *Ngoại lệ giữ mạch Tam Sắc:* Nếu `Target` đang ở `TRI_UNCOMMON_2_OF_3` (`Cam + Xanh lá`), kéo `Tím` vào sẽ ưu tiên Luật #2 thành **Tháp Tam Sắc**; còn kéo `Cam` trực tiếp vào `Tím` đơn lẻ (khi `Magenta` đã mở khóa) sẽ áp Luật #3 thành **`T11 · Magenta`**.
4. **Tạo Trụ Lưỡng Quang (`Rare + Rare` khác loại):**
   - Hai trụ Rare khác nhau (`Nâu đất`, `Ngọc lam`, `Magenta`) gộp lại thành **Trụ Lưỡng Quang (`DUAL_RARE_2_OF_3`)**: giữ thân Trụ đích làm Chủ đạo, gắn Rare kia vào Ô Phụ (đồng thời đánh 2 hiệu ứng Rare độc lập) và **chờ Rare thứ 3 để lên `T12 · Tháp Lăng Kính`**.
   - Nếu một trong hai trụ đang mang màu Common/UnCommon ở ô phụ (`prism_catalyst`), màu đó tự động trở thành **Chất xúc tác thứ 4 nạp sẵn**.
5. **Khác Cấp / Khác Màu Ngoài Công Thức (`Resonance` hoặc `Song Sắc`):**
   - **Thân Chủ đạo:** Trụ có **Bậc cao hơn** luôn làm thân chính (nếu cùng bậc thì `Target` — trụ đứng yên — làm thân chính).
   - **Nếu màu bị hấp thụ là Màu Thành Phần (Cha/Ông) của Thân Chính:** Kích hoạt **Cộng hưởng (`Resonance +1`)** tăng sức mạnh đặc tính chính; nếu trụ chưa có màu phụ khác, có thể giữ hiệu ứng bổ trợ của màu cha ở Ô Phụ.
   - **Nếu màu bị hấp thụ KHÔNG phải Màu Thành Phần:** Gắn vào **Ô Màu Phụ (`secondary_color`)** thành **Trụ Song Sắc** (đòn đánh vừa mang hiệu ứng chính vừa có xác suất kích hiệu ứng phụ).
   - **Quy tắc trần 1 Ô Phụ:** Nếu Thân Chính **đã có** `secondary_color`, UI hiện hộp thoại chọn nhanh: **[Thay Ô Phụ bằng màu mới]** hoặc **[Chuyển thành +1★ phụ trợ / Hủy gộp]** — không bao giờ làm mất màu âm thầm.
   - **Đặc thù của Trụ Rare khi hấp thụ Common/UnCommon:** Ngoài việc nhận Cộng hưởng hoặc Song Sắc, Trụ Rare ghi nhận màu Common/UnCommon vừa hấp thụ vào `prism_catalyst` để dùng làm nguyên liệu thứ 4 nếu sau này tiến hóa lên `T12 · Tháp Lăng Kính`.

---

## 3. Bảng Tổ Hợp Gộp Trụ Đầy Đủ

### 3.1. Tổ hợp Cùng Cấp (Same-Tier)

#### A. Cùng màu (`12` cặp — Cấp sao `★1 → ★2 → ★3`)
- Mọi cặp `Txx + Txx` (từ `T01` đến `T12`, kể cả `T12b + T12b`) đều nâng `star_tier` lên `★2` rồi `★3`.
- Giữ nguyên `secondary_color`, `fusion_track`, `prism_catalyst`, cộng dồn `resonance_stacks` (tối đa `2`).

#### B. `Common × Common` khác màu (Đủ `10` cặp)
| Cặp gộp (`A + B`) | Nếu đã mở khóa trụ đích | Nếu chưa mở khóa / Ngoài công thức |
|---|---|---|
| **Đỏ + Vàng** | Tiến hóa **`T06 · Pháo Cổng Cam`** | Song Sắc Common (`Target` chính + `Source` phụ) |
| **Vàng + Xanh da trời** | Tiến hóa **`T07 · Tháp Gai Xanh`** | Song Sắc Common (`Target` chính + `Source` phụ) |
| **Xanh da trời + Đỏ** | Tiến hóa **`T08 · Tháp Lôi Tím`** | Song Sắc Common (`Target` chính + `Source` phụ) |
| **Đỏ + Đen** | Song Sắc Common (`Target` chính + `Source` phụ: thuần + giảm giáp) | ← |
| **Đỏ + Trắng** | Song Sắc Common (`Target` chính + `Source` phụ: thuần + xuyên 3 quái) | ← |
| **Vàng + Đen** | Song Sắc Common (`Target` chính + `Source` phụ: buff tốc + giảm giáp) | ← |
| **Vàng + Trắng** | Song Sắc Common (`Target` chính + `Source` phụ: buff tốc + xuyên 3 quái) | ← |
| **Xanh da trời + Đen** | Song Sắc Common (`Target` chính + `Source` phụ: làm chậm kép + giảm giáp) | ← |
| **Xanh da trời + Trắng** | Song Sắc Common (`Target` chính + `Source` phụ: làm chậm kép + xuyên 3 quái) | ← |
| **Đen + Trắng** | Song Sắc Common (`Target` chính + `Source` phụ: giảm giáp + xuyên 3 quái) | ← |

#### C. `UnCommon × UnCommon` khác màu (Đủ `3` cặp)
| Cặp gộp (`A + B`) | Kết quả | Cơ chế & Bước tiếp theo |
|---|---|---|
| **Cam + Tím** | Nếu đã mở `T11`: Tiến hóa **`T11 · Tháp Cầu Điện Magenta`**.<br>Nếu chưa mở `T11`: **`Target [phụ Source]`** (`TRI_UNCOMMON_2_OF_3`) | Khi tiến hóa `Magenta`: vừa đánh sét + 7 cầu nổ.<br>Nếu giữ trạng thái `2/3`: gộp tiếp `Xanh lá` → **`T12b · Tháp Tam Sắc`**. |
| **Cam + Xanh lá** | **Song Sắc `Target [phụ Source]`** (`TRI_UNCOMMON_2_OF_3`) | Nổ lan AoE + Vùng cây làm chậm & DoT. Gộp tiếp `Tím` → **`T12b · Tháp Tam Sắc`**. |
| **Xanh lá + Tím** | **Song Sắc `Target [phụ Source]`** (`TRI_UNCOMMON_2_OF_3`) | Vùng cây DoT + Sét lan thả 7 cầu. Gộp tiếp `Cam` → **`T12b · Tháp Tam Sắc`**. |

#### D. `Rare × Rare` khác màu (Đủ `3` cặp)
| Cặp gộp (`Target + Source`) | Kết quả | Cơ chế & Bước tiếp theo (`3/3 Lăng Kính`) |
|---|---|---|
| **Nâu đất + Ngọc lam** | **Lưỡng Quang `Nâu [phụ Ngọc lam]`** *(hoặc ngược lại theo Target)*, trạng thái `DUAL_RARE_2_OF_3` | Pháo vừa nổ lan giảm giáp vừa có xác suất sinh rừng băng lâm. Gộp thêm **`Magenta`** → **`T12 · Tháp Lăng Kính`**. |
| **Ngọc lam + Magenta** | **Lưỡng Quang `Ngọc lam [phụ Magenta]`**, trạng thái `DUAL_RARE_2_OF_3` | Rừng băng lâm kèm xác suất sét lan & 7 cầu nổ. Gộp thêm **`Nâu đất`** → **`T12 · Tháp Lăng Kính`**. |
| **Magenta + Nâu đất** | **Lưỡng Quang `Magenta [phụ Nâu]`**, trạng thái `DUAL_RARE_2_OF_3` | Sét cầu nổ kèm xác suất nổ lan giảm giáp. Gộp thêm **`Ngọc lam`** → **`T12 · Tháp Lăng Kính`**. |

---

### 3.2. Tổ hợp Khác Cấp (Cross-Tier)

#### A. `Common × UnCommon` (Đủ `15` cặp — Thân UnCommon luôn là Chủ đạo)
| UnCommon \ Common | **Đỏ** | **Vàng** | **Xanh da trời** | **Đen** | **Trắng** |
|---|---|---|---|---|---|
| **Cam** *(Đỏ+Vàng)* | **Cộng hưởng Cam (Đỏ):** Nổ lan rộng hơn + phần trăm sát thương nổ chuyển thành sát thương thuần. | **Cộng hưởng Cam (Vàng):** Nổ lan + khi nổ tăng tốc đánh cho trụ cạnh bên. | **Song Sắc `Cam [Xanh]`:** Đạn nổ lan kèm làm chậm tốc chạy & tốc đánh cụm quái. | **Nếu mở `T09`: Tiến hóa `Pháo Phá Giáp Nâu`**. *(Chưa mở: Song Sắc `Cam [Đen]`)* | **Song Sắc `Cam [Trắng]`:** Đạn chính xuyên trước khi phát nổ / mảnh đạn xuyên quái. |
| **Xanh lá** *(Vàng+Xanh)* | **Song Sắc `Xanh lá [Đỏ]`:** Vùng cây DoT có xác suất nhảy tick sát thương thuần. | **Cộng hưởng Xanh lá (Vàng):** Vùng cây kích hoạt nhanh hơn & buff nhẹ tốc đánh trụ gần. | **Nếu mở `T10`: Tiến hóa `Tháp Băng Lâm (Ngọc lam)`**. *(Chưa mở: Cộng hưởng `Xanh lá [Xanh]`)* | **Song Sắc `Xanh lá [Đen]`:** Vùng cây làm chậm kèm giảm giáp quái đứng trong bụi gai. | **Song Sắc `Xanh lá [Trắng]`:** Hạt giống xuyên tới 3 quái, có cơ hội gieo nhiều bụi gai hơn. |
| **Tím** *(Xanh+Đỏ)* | **Cộng hưởng Tím (Đỏ):** Sét lan & cầu điện có xác suất nhảy sát thương thuần. | **Song Sắc `Tím [Vàng]`:** Khi sét lan kích hoạt, tăng tốc đánh ngắn cho trụ lân cận. | **Cộng hưởng Tím (Xanh):** Sét lan làm chậm tốc chạy & tốc đánh các mục tiêu bị giật. | **Song Sắc `Tím [Đen]`:** Sét lan kèm giảm giáp mục tiêu trước khi 7 cầu điện rơi xuống. | **Song Sắc `Tím [Trắng]`:** Tia sét đầu xuyên thẳng 3 quái trước khi tẻ nhánh sét lan. |

#### B. `Common × Rare` (Đủ `15` cặp — Thân Rare luôn là Chủ đạo + Lưu làm Chất xúc tác thứ 4 Lăng Kính)
Mọi phép gộp `Common → Rare` đều tự động nạp `Common` vào **`prism_catalyst`** (chất xúc tác thứ 4 cho Lăng kính):

| Rare \ Common | **Đỏ** | **Vàng** | **Xanh da trời** | **Đen** | **Trắng** |
|---|---|---|---|---|---|
| **Nâu đất** *(Cam+Đen = Đỏ+Vàng+Đen)* | **Cộng hưởng (Nâu·Đỏ):** Nổ giảm giáp có xác suất chuyển thành sát thương thuần. | **Cộng hưởng (Nâu·Vàng):** Pháo nổ xong buff tốc đánh cho đồng minh quanh trụ. | **Song Sắc `Nâu [Xanh]`:** Hố nổ giảm giáp kèm làm chậm cả cụm quái. | **Cộng hưởng (Nâu·Đen):** Tăng mạnh mức trừ giáp & thời lượng vỡ giáp. | **Song Sắc `Nâu [Trắng]`:** Mảnh pháo bắn văng xuyên thêm mục tiêu phía sau. |
| **Ngọc lam** *(Lá+Xanh = Vàng+2×Xanh)* | **Song Sắc `Ngọc lam [Đỏ]`:** Rừng băng có xác suất nổ tick sát thương thuần lên quái đóng băng. | **Cộng hưởng (Ngọc·Vàng):** Rừng hình thành dày hơn & hỗ trợ tốc đánh đồng minh. | **Cộng hưởng (Ngọc·Xanh):** Rừng làm chậm sâu hơn & kéo dài thời gian đóng băng. | **Song Sắc `Ngọc lam [Đen]`:** Rừng băng bào mòn giáp quái trước khi đóng băng. | **Song Sắc `Ngọc lam [Trắng]`:** Đòn gieo rừng xuyên qua tối đa 3 quái trên đường thẳng. |
| **Magenta** *(Cam+Tím = 2×Đỏ+Vàng+Xanh)* | **Cộng hưởng (Mag·Đỏ):** Cầu điện nổ AoE mang xác suất sát thương thuần. | **Cộng hưởng (Mag·Vàng):** Mỗi lần kích sét tăng tốc đánh cho cụm trụ quanh cổng. | **Cộng hưởng (Mag·Xanh):** Vụ nổ từ 7 cầu điện làm chậm nặng các quái trúng mảnh. | **Song Sắc `Magenta [Đen]`:** Sét & cầu nổ kèm giảm giáp AoE cho cả đàn quái. | **Song Sắc `Magenta [Trắng]`:** Tia sét sơ cấp xuyên 3 quái, tăng cơ hội tạo nhiều cầu nổ. |

#### C. `UnCommon × Rare` (Đủ `9` cặp — Thân Rare luôn là Chủ đạo + Lưu làm Chất xúc tác thứ 4 Lăng Kính)
| Rare \ UnCommon | **Cam** *(Nổ lan)* | **Xanh lá** *(Cây chậm + DoT)* | **Tím** *(Sét + 7 cầu điện)* |
|---|---|---|---|
| **Nâu đất** *(Cam + Đen)* | **Cộng hưởng Nổ (`Nâu·Cam`):** Tăng `+20%` bán kính nổ, `+1` tầng giảm giáp *(vì Cam là màu thành phần)*. | **Song Sắc `Nâu [Xanh lá]`:** Tại hố pháo nổ giảm giáp có xác suất mọc **vùng cây giữ chân + DoT**. | **Song Sắc `Nâu [Tím]`:** Quái đang bị giảm giáp từ vụ nổ có xác suất trúng **sét lan + 7 cầu điện**. |
| **Ngọc lam** *(Xanh lá + Xanh)* | **Song Sắc `Ngọc lam [Cam]`:** Đòn tạo rừng băng kèm xác suất **nổ lan AoE** lên đám quái đang bị làm chậm. | **Cộng hưởng Rừng (`Ngọc·Lá`):** Rừng rộng hơn, DoT cao hơn & đóng băng lâu hơn *(vì Xanh lá là màu thành phần)*. | **Song Sắc `Ngọc lam [Tím]`:** Quái trong vùng rừng băng có xác suất kích **sét lan + 7 cầu điện** khi chết. |
| **Magenta** *(Cam + Tím)* | **Cộng hưởng Cầu Nổ (`Mag·Cam`):** Tăng bán kính nổ của **7 cầu điện** & tăng xác suất kích sét *(màu thành phần)*. | **Song Sắc `Magenta [Xanh lá]`:** Đòn sét kèm xác suất tạo **vùng cây níu chân quái** ngay dưới cụm cầu nổ. | **Cộng hưởng Sét Lan (`Mag·Tím`):** Sét lan thêm mục tiêu & tăng tốc bay cầu điện *(màu thành phần)*. |

#### D. `Rainbow (Lăng Kính)` & `Tam Sắc (Mini-Prism)` với các Trụ khác
- **`T12 · Lăng Kính + T12 · Lăng Kính`:** Nâng sao `★1 → ★2 → ★3` (mạnh nhất game).
- **`T12b · Tam Sắc + T12b · Tam Sắc`:** Nâng sao `★1 → ★2 → ★3`.
- **`T12 · Lăng Kính` hoặc `T12b · Tam Sắc` + Trụ Common / UnCommon / Rare lẻ:** **Không đổi dạng trụ**; trụ thấp hơn được quy đổi thành **+1 tầng Cộng hưởng** cho hiệu ứng cùng nhánh của Lăng kính / Tam Sắc (tối đa `2` tầng) và dồn `invested_colors` vào trụ (có hộp thoại xác nhận trước khi gộp).

---

### 3.3. Tổ hợp 3 Màu & Chuỗi Gộp Đa Bước

1. **Chuỗi 3 Trụ Common (Ví dụ `Đỏ + Vàng + Đen`):**
   - Bước 1 (`Đỏ + Vàng`) → Tiến hóa **`T06 · Pháo Cổng Cam`** (nếu đã mở `Cam`).
   - Bước 2 (`T06 Cam + Đen`) → Tiến hóa tiếp **`T09 · Pháo Phá Giáp Nâu`** (nếu đã mở `Nâu đất`)!
   - Nếu là 3 Common không tạo chuỗi công thức (ví dụ `Đỏ + Đen + Trắng`): sau khi tạo `Đỏ [phụ Đen]`, gộp `Trắng` vào sẽ mở hộp thoại thay Ô Phụ sang `Trắng` (hoặc giữ `Đen`).
2. **Nghi Thức 3 UnCommon (`Cam + Xanh lá + Tím`):**
   - Gộp 2 màu đầu (`Cam + Xanh lá`, `Xanh lá + Tím`, hoặc `Cam + Tím` khi chưa mở Magenta) → tạo trụ **`2/3 Tam Sắc` (`TRI_UNCOMMON_2_OF_3`)**.
   - Gộp tiếp trụ UnCommon thứ 3 còn lại → tiến hóa thẳng thành **`T12b · Tháp Tam Sắc (Mini-Prism)`** (mỗi đòn bốc chắc chắn `1/3` hiệu ứng UnCommon).
3. **Nghi Thức 3 Rare (`Nâu đất + Ngọc lam + Magenta`):**
   - Gộp 2 trụ Rare đầu → tạo Trụ Lưỡng Quang **`2/3 Lăng Kính` (`DUAL_RARE_2_OF_3`)**.
   - Gộp tiếp trụ Rare thứ 3 còn lại → tiến hóa thẳng thành **`T12 · Tháp Lăng Kính (Rainbow)`** *(không đòi hỏi thêm Lăng kính hay bản vẽ nếu đã có đủ 3 trụ Rare trên sân; vẫn yêu cầu Lăng kính đã khám phá hoặc mở bằng nghi thức sân nếu muốn khóa theo tiến trình — đề xuất cho phép Nghi thức 3 Rare trên sân tự mở khóa và tính là đã khám phá Lăng kính)*.
4. **Chuỗi Đa Bước `UnCommon/Common + Rare + Rare`:**
   - **Bước 1:** Gộp `Cam` vào `Ngọc lam` → **`Ngọc lam [phụ Cam]`** (`prism_catalyst = Cam`).
   - **Bước 2a (gặp `Ngọc lam` cùng loại):** Nâng lên **`Ngọc lam ★2 [phụ Cam]`**, giữ nguyên `prism_catalyst = Cam`.
   - **Bước 2b (gặp `Nâu đất` khác loại):** Thành **`Ngọc lam [phụ Nâu đất]`** với trạng thái `DUAL_RARE_2_OF_3` và **đã nạp sẵn `prism_catalyst = Cam`**.
   - **Bước 3 (gặp `Magenta`):** Hoàn thành đủ 3 Rare + 1 Chất xúc tác nạp sẵn → Bùng sáng tiến hóa thành **`T12 · Tháp Lăng Kính`** nhận thêm `+15%` uy lực cho nhánh hiệu ứng `Cam/Nâu đất`!

---

## 4. Danh mục 6 Nhà Quân Nội Thành (`B01–B06`) & Hệ thống Nâng Sao Roll Skill

- **Vị trí & Luật chung:**
  - Nhà Quân đặt vào **ô nội thành** (bằng thao tác chọn ô trên bản đồ `12×12` hoặc nút Đặt nhanh).
  - Mở khóa Symbol Nhà vào deck khi **đã khám phá đủ Bộ màu mở khóa** của nhà đó (tính theo cùng quy tắc Thợ Xây `S37`: kề `≥2` Symbol công trình, hoặc qua Nhà Nghiên Cứu `S38` + Bản vẽ `S39` cho bậc Rare, hoặc mua giới hạn tại Shop cuối kỳ).
  - **Tự điều quân đầu mỗi wave** theo giới hạn lính của nhà (lính sống sót giữa các wave tập kết lại, chỉ bổ sung đủ phần thiếu; nhà bị phá ngừng xuất quân mới, lính đang trên sân đánh hết wave).
  - **Không cần nạp màu mỗi wave**, nhưng toàn bộ chi phí dựng & nâng sao được lưu trong `invested_colors` để rơi lại nếu nhà bị phá.

### 4.1. Bảng 6 Nhà Quân Nội Thành

| ID | Tên Nhà | Bậc | Bộ màu mở khóa & Chi phí dựng | Quân số mặc định (`0★ → ★3`) | Vai trò chiến thuật |
|---|---|---|---|---|---|
| **B01** | **Nhà Lính** *(Barracks)* | UnCommon | `Đỏ, Cam`<br>*(Xây: `1 Đỏ + 1 Cam`)* | `2 → 2 → 3 → 3` Lính Khiên | Đứng giữ trước cổng, chặn quái cận chiến để trụ AoE & Ari xả sát thương. |
| **B02** | **Nhà Cung** *(Archery Range)* | UnCommon | `Xanh da trời, Xanh lá`<br>*(Xây: `1 Xanh + 1 Xanh lá`)* | `2 → 2 → 3 → 3` Cung Thủ | Đứng sau tường thành, **ưu tiên bắn Quái Cướp Màu** rồi mới bắn quái công thành. |
| **B03** | **Nhà Ngựa** *(Stable)* | UnCommon | `Vàng, Tím`<br>*(Xây: `1 Vàng + 1 Tím`)* | `1 → 1 → 2 → 2` Kỵ Binh | Lao ra khỏi cổng **đánh chặn Quái Cướp đang ôm màu chạy trốn**, rảnh thì hỗ trợ chặn cổng. |
| **B04** | **Nhà Thờ** *(Sanctuary)* | Rare | `Ngọc lam, Trắng`<br>*(Xây: `1 Ngọc lam + 1 Trắng`)* | `1 → 1 → 2 → 2` Tu Sĩ | Hồi máu định kỳ & ban khiên cho **Nami** cùng lính bị thương quanh tuyến đầu. |
| **B05** | **Nhà Pháp Thuật** *(Arcane Hall)* | Rare | `Magenta, Tím`<br>*(Xây: `1 Magenta + 1 Tím`)* | `1 → 2 → 2 → 3` Pháp Sư Màu | Bắn đạn phép màu AoE từ nội thành, làm yếu giáp phép & kích debuff màu theo khu vực. |
| **B06** | **Nhà Cơ Giới / Nhà Xe** *(Siege Workshop)* | Rare | `Nâu đất, Đen`<br>*(Xây: `1 Nâu đất + 1 Đen`)* | `1 → 1 → 1 → 2` Xe Cơ Giới | Xe bọc thép hạng nặng chạy tuyến cổng; tông đẩy lùi cụm quái & phá giáp công thành. |

### 4.2. Luật Nâng Sao `0★ → ★1 → ★2 → ★3` & Bảng Tỷ Lệ Roll Skill

Người chơi nâng sao Nhà Quân trong pha `PREP` theo **1 trong 2 cách**:
1. **Gộp thẻ/nhà trùng loại:** Thả thêm 1 thẻ Nhà Quân cùng ID (`B01..B06`) lên nhà đang có trên sân.
2. **Chi màu nâng trực tiếp:** Trả đúng `1` lần chi phí màu xây của nhà đó ở bậc `0★→★1`, `1.5×` (làm tròn lên) ở `★1→★2`, và `2×` ở `★2→★3`.

Mỗi lần lên sao, quân của nhà được tăng `+25%` Máu & `+20%` Sát thương/Hiệu lực, đồng thời **roll mở khóa Skill ngẫu nhiên (không trùng)** theo bảng tỷ lệ dưới đây:

| Bậc sao | Quy tắc số Skill | Xác suất roll khi vừa đạt bậc sao này | Ghi chú |
|---|---|---|---|
| **0★** *(Mới dựng)* | **0 Skill** | `100%` có 0 Skill (chỉ đánh/chặn cơ bản) | Tiêu chuẩn đầu trận ngay khi vừa xây. |
| **★1** | **Tối đa 1 Skill** | **`75%` mở 1 Skill** · `25%` trượt (0 Skill) | Nếu đã có 0 Skill, roll ngay 1 skill từ pool 3 skill của nhà; có thể dùng **Re-roll bằng 1 Đen + 1 Trắng** ở `PREP` nếu trượt. |
| **★2** | **Cơ hội có 2 Skill** | **`65%` mở thêm 1 Skill** *(tổng có thể đạt 2 Skill nếu ★1 đã trúng; nếu ★1 trượt thì tối thiểu đạt 1 Skill)* · `35%` không thêm | Bảo hiểm may rủi: lên `★2` **chắc chắn có ít nhất 1 Skill**, và có cơ hội đạt **2 Skill**. |
| **★3** | **Cơ hội có 3 Skill** | **`55%` mở thêm Skill cho tới 3 Skill** *(bảo đảm tối thiểu có 2 Skill ở ★3)* · `45%` giữ mức hiện tại (tối thiểu 2 Skill) | Mốc đỉnh của nhà quân; mở rộng giới hạn quân số & sức mạnh tối đa. |

*(Lưu ý cân bằng playtest: Tỷ lệ `75% / 65% / 55%` có thể tinh chỉnh dễ dàng qua data config mà không đổi cấu trúc code.)*

### 4.3. Pool 3 Skill riêng cho từng Nhà Quân

- **B01 · Nhà Lính (Lính Khiên):**
  1. *Khiên Thép Nét Mực:* Giảm `25%` sát thương vật lý nhận vào từ quái công thành.
  2. *Lá Chắn Ghìm Chân:* Mỗi lính khiên chặn được **2 quái** cùng lúc thay vì 1.
  3. *Phản Đòn Khiêu Khích:* Khi bị đánh trúng, có `25%` đẩy lùi nhẹ và kéo aggro quái xung quanh khỏi tường thành.
- **B02 · Nhà Cung (Cung Thủ):**
  1. *Tên Đánh Dấu Cướp:* Bắn trúng Quái Cướp làm lộ dấu & khiến nó chịu thêm `+15%` sát thương từ mọi trụ.
  2. *Loạt Tên Kép:* Mỗi 4 phát bắn ra 2 mũi tên cùng lúc vào 2 mục tiêu gần nhau.
  3. *Tên Cắt Tốc:* Mũi tên làm chậm tốc chạy của Quái Cướp đang ôm màu đi `25%` trong `2.5s`.
- **B03 · Nhà Ngựa (Kỵ Binh):**
  1. *Xung Kích Chặn Đường:* Đòn lao đầu tiên vào Quái Cướp gây `2×` sát thương và làm **choáng `1.2s`** (cướp lại nhịp chạy).
  2. *Vó Ngựa Thu Hồi:* Khi hạ gục Quái Cướp đang mang màu, Kỵ Binh có thể **nhặt hộ và tự mang màu chạy thẳng về Nhà Thu Gom**.
  3. *Đạp Tan Đội Hình:* Chém quét AoE nhỏ quanh mục tiêu mỗi `4s`.
- **B04 · Nhà Thờ (Tu Sĩ):**
  1. *Nước Thánh Phục Hồi:* Tia hồi máu nhảy nảy sang **thêm 1 đồng minh** gần nhất (`60%` lượng hồi).
  2. *Vòng Sáng Niêm Phong:* Mỗi `8s` ban cho **Nami** và lính quanh cổng lớp khiên màu bằng `15%` Máu tối đa trong `4s`.
  3. *Thanh Tẩy Mực Đen:* Giải trừ hiệu ứng giảm giáp/làm chậm trên lính đồng minh và hồi nhẹ HP cho đoạn tường gần nhất khi ngoài giao tranh.
- **B05 · Nhà Pháp Thuật (Pháp Sư Màu):**
  1. *Vệt Sơn Nổ:* Đạn phép để lại vệt màu `2.5s` gây sát thương DoT nhẹ lên quái đi qua.
  2. *Cộng Hưởng Sắc Tố:* Quái trúng phép chịu thêm `+12%` sát thương từ các đòn kích hiệu ứng màu (`Đỏ/Cam/Tím/Magenta...`).
  3. *Cầu Phép Chia Nhánh:* Mỗi 3 phát bắn tự tách thành 2 cầu phép nhỏ tìm 2 mục tiêu khác nhau.
- **B06 · Nhà Cơ Giới / Nhà Xe (Xe Cơ Giới):**
  1. *Mũi Khoan Phá Giáp:* Đòn húc của xe giảm `30%` giáp mục tiêu trong `4s`.
  2. *Lưới Cản Trước Cổng:* Xe húc đẩy lùi cả cụm quái nhỏ ra khỏi phạm vi tường `BREACH` (hỗ trợ đắc lực cho **Breach Repair Lock**).
  3. *Pháo Mảnh Dự Phòng:* Khi xe còn trên `50%` máu, tự bắn thêm loạt đạn mảnh tầm gần mỗi `3.5s`.
