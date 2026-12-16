import { HEROES, SYMBOLS, TOWERS } from "../data/factions/fantasy_aethel";
import { ELEMENT_LIST } from "../data/shared/elements";
import { ITEM_LIST } from "../data/shared/items";
import {
  BenchCard,
  DraftState,
  GemElement,
  HeroId,
  ItemId,
  PlacedHero,
  PlacedTower,
  ShopState,
  SymbolId,
} from "../data/types";
import { RngFn } from "./slotEngine";

export interface TaxResolution {
  paid: number;
  shortfall: number;
  nextGold: number;
  nextDebt: number;
  nextDebtStrikes: number;
  gameOver: boolean;
}

export function applyTaxPayment(
  gold: number,
  stageTax: number,
  currentDebt: number,
  currentStrikes: number,
  allowDebt: boolean,
): TaxResolution {
  const totalDue = stageTax + currentDebt;
  if (gold >= totalDue) {
    return {
      paid: totalDue,
      shortfall: 0,
      nextGold: gold - totalDue,
      nextDebt: 0,
      nextDebtStrikes: 0,
      gameOver: false,
    };
  }
  if (!allowDebt) {
    throw new Error("Insufficient gold to pay tax without deferring debt.");
  }
  const shortfall = totalDue - gold;
  const nextDebt = Math.ceil(shortfall * 1.2);
  const nextDebtStrikes = currentStrikes + 1;
  return {
    paid: gold,
    shortfall,
    nextGold: 0,
    nextDebt,
    nextDebtStrikes,
    gameOver: nextDebtStrikes >= 3,
  };
}

export function getTowerSellValue(tower: PlacedTower): number {
  return TOWERS[tower.towerId].sellValues[tower.star - 1];
}

export function getHeroSellValue(hero: PlacedHero): number {
  return HEROES[hero.heroId].sellValues[hero.star - 1];
}

export function getBenchCardSellValue(card: BenchCard): number {
  if (card.kind === "TOWER") {
    return TOWERS[card.towerId].sellValues[card.star - 1];
  }
  return HEROES[card.heroId].sellValues[card.star - 1];
}

export function generateDraft(ownedItems: ItemId[], rng: RngFn = Math.random): DraftState {
  const unownedItems = ITEM_LIST.filter((it) => !ownedItems.includes(it.id));
  const shuffledItems = [...unownedItems].sort(() => rng() - 0.5).slice(0, 3).map((it) => it.id);

  return {
    items: shuffledItems,
    pickedItem: null,
  };
}

export function generateShop(ownedItems: ItemId[], rerollCount = 0, rng: RngFn = Math.random): ShopState {
  const heroIds = (Object.keys(HEROES) as HeroId[]).sort(() => rng() - 0.5).slice(0, 2);
  const gems = [...ELEMENT_LIST].sort(() => rng() - 0.5).slice(0, 2).map((g) => g.id as GemElement);
  const unowned = ITEM_LIST.filter((it) => !ownedItems.includes(it.id)).sort(() => rng() - 0.5);
  const items = unowned.slice(0, 2).map((it) => it.id);

  return {
    heroes: heroIds,
    gems,
    items,
    rerollCount,
  };
}

export function getShopRerollCost(rerollCount: number): number {
  return 5 + rerollCount * 3;
}

export const REROLL_TOKEN_COST = 6;
export const REMOVAL_TOKEN_COST = 8;

export function describeSymbol(symbolId: SymbolId): string {
  const s = SYMBOLS[symbolId];
  return `${s.name}: ${s.synergyDesc}`;
}
