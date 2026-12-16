import { ItemDef, ItemId } from "../types";

export const ITEMS: Record<ItemId, ItemDef> = {
  item_gear: {
    id: "item_gear",
    name: "Bánh Răng Mạ Vàng",
    cost: 20,
    icon: "⚙️",
    desc: "Miễn phí Spin (0G) & hoàn thêm +1G mỗi lượt quay!",
  },
  item_seal: {
    id: "item_seal",
    name: "Con Dấu Thành Chủ",
    cost: 25,
    icon: "👑",
    desc: "4 ô ở 4 góc lưới 4×5 luôn được nhân ×2 Vàng & Tài nguyên.",
  },
  item_magnet: {
    id: "item_magnet",
    name: "Nam Châm Khoáng Sản",
    cost: 25,
    icon: "🧲",
    desc: "Tăng +40% xu hướng Quặng Đá và Thợ Rèn rơi cạnh nhau trên lưới 4×5.",
  },
  item_ledger: {
    id: "item_ledger",
    name: "Sổ Cái Kép",
    cost: 30,
    icon: "📒",
    desc: "Lượt Spin cuối cùng của mỗi Kỳ được nhân ×2 toàn bộ Vàng!",
  },
  item_blueprint: {
    id: "item_blueprint",
    name: "Bản Thảo Hoàng Gia",
    cost: 30,
    icon: "📜",
    desc: "Gấp đôi trọng số xuất hiện các ô Trứng Trụ & Lệnh Chiêu Mộ trên lưới 4×5.",
  },
  item_horn: {
    id: "item_horn",
    name: "Kèn Triệu Tập",
    cost: 35,
    icon: "🎺",
    desc: "Cứ mỗi 4 lượt Spin, chắc chắn triệu hồi thêm 1 Hero ★1 vào Bench!",
  },
  item_insurance: {
    id: "item_insurance",
    name: "Bảo Hiểm Ô Trống",
    cost: 20,
    icon: "🛡️",
    desc: "Mỗi ô Trống còn lại trên lưới 4×5 hoàn trả +1 Vàng.",
  },
  item_conveyor: {
    id: "item_conveyor",
    name: "Dây Chuyền Hàng Ngang",
    cost: 30,
    icon: "🔗",
    desc: "Có 3 ô giống hệt nhau liền kề trên cùng 1 hàng ngang → thưởng +12 Vàng!",
  },
  item_furnace: {
    id: "item_furnace",
    name: "Lò Chuyển Hóa",
    cost: 25,
    icon: "🔥",
    desc: "Mỗi lượt Spin nếu tổng Gỗ + Đá + Mana ≥ 10 → thưởng thêm +6 Vàng.",
  },
  item_hourglass: {
    id: "item_hourglass",
    name: "Đồng Hồ Cát May Mắn",
    cost: 30,
    icon: "⏳",
    desc: "Tăng +1 lượt Spin tối đa trong mỗi Kỳ Thuế!",
  },
  item_guild: {
    id: "item_guild",
    name: "Thương Hội Liên Minh",
    cost: 35,
    icon: "🏛️",
    desc: "Mọi Symbol Thương Gia & Kho Bạc trên lưới 4×5 cộng thêm +3 Vàng nền.",
  },
  item_dice: {
    id: "item_dice",
    name: "Xúc Xắc Bạc",
    cost: 25,
    icon: "🎲",
    desc: "Cho phép Khóa (Lock) tối đa 2 ô trên lưới 4×5 giữ nguyên sang lượt Spin kế.",
  },
};

export const ITEM_LIST: ItemDef[] = Object.values(ITEMS);
