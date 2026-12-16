import { describe, expect, it } from "vitest";
import { FACTIONS } from "../../data/factions/fantasy_aethel";
import { DeckEntry, PlacedTower } from "../../data/types";
import { applyTaxPayment, getTowerSellValue } from "../economyEngine";
import {
  createDeckEntry,
  createRng,
  generatePostSpinChoices,
  getEffectiveSpinCost,
  getMaxSpinsForStage,
  GRID_SIZE,
  resolveSpin,
} from "../slotEngine";
import {
  applyHitToEnemy,
  calculateDamage,
  createInitialSimulation,
  getStarMultiplier,
  spawnEnemy,
  stepTD,
} from "../tdEngine";

function makeDeck(ids: DeckEntry["symbolId"][]): DeckEntry[] {
  return ids.map((sid, idx) => ({
    ...createDeckEntry(sid),
    uid: `u_${idx}_${sid}`,
  }));
}

describe("SlotEngine (Luck be a Landlord 4x5)", () => {
  it("uses 4x5 (20 slots), 1G cost, anti-soft-lock 0G, and hourglass +1 max spin", () => {
    expect(GRID_SIZE).toBe(20);
    expect(getEffectiveSpinCost(1, [], 10)).toBe(1);
    expect(getEffectiveSpinCost(1, [], 0)).toBe(0);
    expect(getEffectiveSpinCost(1, ["item_gear"], 10)).toBe(0);
    expect(getMaxSpinsForStage(5, [])).toBe(5);
    expect(getMaxSpinsForStage(5, ["item_hourglass"])).toBe(6);

    const choices = generatePostSpinChoices(1, createRng(12));
    expect(choices).toHaveLength(3);
    expect(new Set(choices).size).toBe(3);
    expect(choices).not.toContain("sym_ancient_forest");
  });

  it("destroys adjacent Quarry via Blacksmith and permanently scales Blacksmith +1G", () => {
    // Fill 20 slots with 10 Blacksmiths and 10 Quarries so adjacency is guaranteed
    const ids: DeckEntry["symbolId"][] = [
      ...Array(10).fill("sym_blacksmith"),
      ...Array(10).fill("sym_quarry"),
    ];
    const deck = makeDeck(ids);
    const { result, nextDeck } = resolveSpin({
      deck,
      items: [],
      lockedIndices: [],
      prevGrid: null,
      baseSpinCost: 1,
      currentGold: 10,
      spinsCompletedInStage: 0,
      maxSpinsInStage: 5,
      totalSpinsRun: 0,
      placedTowerCount: 0,
      benchCount: 0,
      maxBench: 8,
      rng: createRng(42),
    });

    // At least one Quarry must be destroyed and at least one Blacksmith permanently scaled
    const remainingQuarries = nextDeck.filter((d) => d.symbolId === "sym_quarry").length;
    const scaledSmiths = nextDeck.filter((d) => d.symbolId === "sym_blacksmith" && d.permanentBonus > 0);
    expect(remainingQuarries).toBeLessThan(10);
    expect(scaledSmiths.length).toBeGreaterThan(0);
    expect(result.events.some((e) => e.kind === "destroy")).toBe(true);
  });

  it("mutually destroys Key + Chest for +22G", () => {
    const ids: DeckEntry["symbolId"][] = [
      ...Array(10).fill("sym_key"),
      ...Array(10).fill("sym_chest"),
    ];
    const deck = makeDeck(ids);
    const { result, nextDeck } = resolveSpin({
      deck,
      items: [],
      lockedIndices: [],
      prevGrid: null,
      baseSpinCost: 1,
      currentGold: 10,
      spinsCompletedInStage: 0,
      maxSpinsInStage: 5,
      totalSpinsRun: 0,
      placedTowerCount: 0,
      benchCount: 0,
      maxBench: 8,
      rng: createRng(5),
    });
    expect(nextDeck.length).toBeLessThan(20);
    expect(result.gold).toBeGreaterThanOrEqual(40);
  });

  it("transforms Sapling into Ancient Forest after 2 spins and hatches Dragon Egg after 3 spins", () => {
    let deck = makeDeck(["sym_sapling", "sym_bp_dragon"]);
    const benchDropsTotal: number[] = [];

    for (let spin = 0; spin < 3; spin++) {
      const { result, nextDeck } = resolveSpin({
        deck,
        items: [],
        lockedIndices: [],
        prevGrid: null,
        baseSpinCost: 1,
        currentGold: 10,
        spinsCompletedInStage: spin,
        maxSpinsInStage: 5,
        totalSpinsRun: spin,
        placedTowerCount: 0,
        benchCount: 0,
        maxBench: 8,
        rng: createRng(10 + spin),
      });
      deck = nextDeck;
      if (result.benchDrops.length > 0) benchDropsTotal.push(result.benchDrops.length);
      if (spin === 1) {
        expect(deck.some((d) => d.symbolId === "sym_ancient_forest")).toBe(true);
      }
    }

    // Dragon Egg hatched on 3rd spin into dragon_spire and removed itself from deck
    expect(benchDropsTotal.length).toBe(1);
    expect(deck.some((d) => d.symbolId === "sym_bp_dragon")).toBe(false);
  });

  it("applies Empty Insurance, Assembly Conveyor, and Silver Dice locks on 4x5", () => {
    const starter = makeDeck(FACTIONS.fantasy_aethel.starterDeck);
    const first = resolveSpin({
      deck: starter,
      items: ["item_insurance", "item_dice"],
      lockedIndices: [],
      prevGrid: null,
      baseSpinCost: 1,
      currentGold: 10,
      spinsCompletedInStage: 0,
      maxSpinsInStage: 5,
      totalSpinsRun: 0,
      placedTowerCount: 0,
      benchCount: 0,
      maxBench: 8,
      rng: createRng(7),
    });
    // 7 starter symbols => 13 empty slots on 4x5 => +13G from item_insurance alone
    expect(first.result.gold).toBeGreaterThanOrEqual(15);

    const coinCell = first.result.grid.find((c) => c.symbolId === "sym_coin")!;
    const second = resolveSpin({
      deck: first.nextDeck,
      items: ["item_dice"],
      lockedIndices: [coinCell.index],
      prevGrid: first.result.grid,
      baseSpinCost: 1,
      currentGold: 10,
      spinsCompletedInStage: 1,
      maxSpinsInStage: 5,
      totalSpinsRun: 1,
      placedTowerCount: 0,
      benchCount: 0,
      maxBench: 8,
      rng: createRng(99),
    });
    expect(second.result.grid[coinCell.index].symbolId).toBe("sym_coin");
    expect(second.result.grid[coinCell.index].locked).toBe(true);

    const fullCoins = makeDeck(Array(20).fill("sym_coin") as DeckEntry["symbolId"][]);
    const conv = resolveSpin({
      deck: fullCoins,
      items: ["item_conveyor"],
      lockedIndices: [],
      prevGrid: null,
      baseSpinCost: 1,
      currentGold: 10,
      spinsCompletedInStage: 0,
      maxSpinsInStage: 5,
      totalSpinsRun: 0,
      placedTowerCount: 0,
      benchCount: 0,
      maxBench: 8,
      rng: createRng(1),
    });
    // 20 coins * 2G = 40G + 4 rows * 12G = 88G
    expect(conv.result.gold).toBe(88);
  });
});

describe("EconomyEngine", () => {
  it("clears debt and resets strikes when full tax + debt is paid", () => {
    const res = applyTaxPayment(100, 45, 24, 2, false);
    expect(res.nextGold).toBe(31);
    expect(res.nextDebt).toBe(0);
    expect(res.nextDebtStrikes).toBe(0);
    expect(res.gameOver).toBe(false);
  });

  it("carries over ceil(shortfall * 1.2) and triggers Game Over on 3rd consecutive strike", () => {
    const s1 = applyTaxPayment(10, 25, 0, 0, true);
    expect(s1.shortfall).toBe(15);
    expect(s1.nextDebt).toBe(18);
    expect(s1.nextDebtStrikes).toBe(1);
    expect(s1.gameOver).toBe(false);

    const s2 = applyTaxPayment(10, 45, s1.nextDebt, s1.nextDebtStrikes, true);
    expect(s2.nextDebtStrikes).toBe(2);
    expect(s2.gameOver).toBe(false);

    const s3 = applyTaxPayment(0, 75, s2.nextDebt, s2.nextDebtStrikes, true);
    expect(s3.nextDebtStrikes).toBe(3);
    expect(s3.gameOver).toBe(true);
  });

  it("computes 50% fire-sale tower values from Balance Spec", () => {
    const tower: PlacedTower = {
      uid: "t1",
      plotId: 0,
      towerId: "dragon_spire",
      star: 2,
      gems: [],
      cooldown: 0,
      attackCount: 0,
      recoil: 0,
      dragonSweepTimer: 4,
      frozenTimer: 0,
    };
    expect(getTowerSellValue(tower)).toBe(32);
  });
});

describe("TDEngine", () => {
  it("computes PHYS vs MAGIC armor formula and Star scaling accurately", () => {
    expect(calculateDamage(100, "PHYS", 100, 0)).toBe(50);
    expect(calculateDamage(100, "MAGIC", 150, 0)).toBe(100);
    expect(calculateDamage(40, "TRUE", 200, 200)).toBe(40);
    expect(getStarMultiplier(1)).toBe(1.0);
    expect(getStarMultiplier(2)).toBe(1.75);
    expect(getStarMultiplier(3)).toBe(2.8);
  });

  it("triggers Melt (1.5x) reaction with 1.5s per-target cooldown", () => {
    const sim = createInitialSimulation("vanguard");
    const foe = spawnEnemy("iron_knight", 1.0);
    const startHp = foe.hp;
    sim.enemies.push(foe);

    applyHitToEnemy(sim, foe, 100, "PHYS", ["FIRE", "ICE"], false);
    const afterFirst = startHp - foe.hp;
    expect(foe.reactionCooldown).toBeCloseTo(1.5, 2);

    const hpBeforeSecond = foe.hp;
    applyHitToEnemy(sim, foe, 100, "PHYS", ["FIRE", "ICE"], false);
    const secondDmg = hpBeforeSecond - foe.hp;
    expect(afterFirst).toBeGreaterThan(secondDmg);
  });

  it("respawns downed Hero after 12s (9s at ★3)", () => {
    const sim = createInitialSimulation("vanguard");
    const hero = sim.heroes[0];
    hero.hp = 0;
    hero.downedTimer = 12;

    for (let i = 0; i < 250; i++) {
      stepTD(sim, 0.05, 1.0);
    }
    expect(hero.downedTimer).toBe(0);
    expect(hero.hp).toBe(hero.maxHp);
  });
});
