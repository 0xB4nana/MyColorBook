import { ElementDef, GemElement, ReactionDef } from "../types";

export const ELEMENTS: Record<GemElement, ElementDef> = {
  FIRE: {
    id: "FIRE",
    name: "Ngọc Lửa",
    color: "#f97316",
    shopCost: 20,
    assetKey: "gems/gem_fire",
    shortDesc: "Thiêu đốt +30% ATK trong 3s & nổ 25% ATK khi chết (+25% DMG vs Goblin/Phản loạn)",
  },
  ICE: {
    id: "ICE",
    name: "Ngọc Băng",
    color: "#38bdf8",
    shopCost: 20,
    assetKey: "gems/gem_ice",
    shortDesc: "Làm chậm 35% (2.5s), đóng băng 0.8s mỗi 5 đòn (+25% DMG vs Nhanh/Xe)",
  },
  LIGHTNING: {
    id: "LIGHTNING",
    name: "Ngọc Sét",
    color: "#facc15",
    shopCost: 20,
    assetKey: "gems/gem_lightning",
    shortDesc: "Mỗi đòn thứ 3 nảy 3 mục tiêu 60% ATK MAGIC (+25% DMG vs Bay/Giáp Sắt)",
  },
  POISON: {
    id: "POISON",
    name: "Ngọc Độc",
    color: "#22c55e",
    shopCost: 22,
    assetKey: "gems/gem_poison",
    shortDesc: "Trừ 30% Armor (4s) + đốt 2% MaxHP/s TRUE DMG (+25% DMG vs Boss/Giáp Dày)",
  },
  LIGHT: {
    id: "LIGHT",
    name: "Ngọc Ánh Sáng",
    color: "#fef08a",
    shopCost: 24,
    assetKey: "gems/gem_light",
    shortDesc: "+20% Crit, giảm 60% hồi máu địch, kết liễu rơi +2G (+25% DMG vs Pháp Sư/Boss)",
  },
};

export const ELEMENT_LIST: ElementDef[] = Object.values(ELEMENTS);

export const REACTIONS: ReactionDef[] = [
  {
    pair: ["FIRE", "ICE"],
    id: "melt",
    name: "Sốc Nhiệt (Melt)",
    color: "#fb923c",
    desc: "Nổ tức thì ×1.50 sát thương đòn kích hoạt & xóa làm chậm.",
  },
  {
    pair: ["ICE", "LIGHTNING"],
    id: "superconduct",
    name: "Siêu Dẫn (Superconduct)",
    color: "#7dd3fc",
    desc: "Nổ băng điện AoE (50% ATK MAGIC), trừ 40% Armor & chậm 25% trong 3s.",
  },
  {
    pair: ["FIRE", "POISON"],
    id: "combustion",
    name: "Khí Nổ (Combustion)",
    color: "#a3e635",
    desc: "Kích nổ độc AoE (120% ATK MAGIC) & lan Độc sang 3 quái kề bên!",
  },
  {
    pair: ["LIGHTNING", "POISON"],
    id: "corrosive_arc",
    name: "Ăn Mòn Chuỗi",
    color: "#4ade80",
    desc: "Sét nảy mang hiệu ứng trừ 30% Armor lên tối đa 3 mục tiêu.",
  },
  {
    pair: ["LIGHT", "FIRE"],
    id: "solar_flare",
    name: "Thánh Hỏa (Solar Flare)",
    color: "#fde047",
    desc: "Gây thêm +45% ATK TRUE DMG & mù mắt giảm 30% sát thương quái.",
  },
  {
    pair: ["LIGHT", "ICE"],
    id: "prism_freeze",
    name: "Giam Cầm Pha Lê",
    color: "#bae6fd",
    desc: "Đóng băng cứng 1.4s; nếu chết trong lúc đóng băng rơi +3G!",
  },
];

export function findReaction(a: GemElement, b: GemElement): ReactionDef | null {
  if (a === b) return null;
  return (
    REACTIONS.find(
      (r) => (r.pair[0] === a && r.pair[1] === b) || (r.pair[0] === b && r.pair[1] === a),
    ) ?? null
  );
}
