import { HEROES, SYMBOL_LIST, SYMBOLS } from "../data/factions/fantasy_aethel";
import {
  BenchCard,
  DeckEntry,
  HeroId,
  ItemId,
  SlotCell,
  SpinEvent,
  SpinResult,
  SymbolId,
  SynergyLink,
  TowerId,
} from "../data/types";

export const GRID_ROWS = 4;
export const GRID_COLS = 5;
export const GRID_SIZE = GRID_ROWS * GRID_COLS; // 20 slots (Luck be a Landlord 4x5)
export const CORNER_INDICES = new Set([0, 4, 15, 19]);

export type RngFn = () => number;

export function createRng(seed: number): RngFn {
  let s = seed >>> 0 || 1;
  return () => {
    s = (s * 1664525 + 1013904223) >>> 0;
    return s / 4294967296;
  };
}

export function createUid(prefix: string, rng: RngFn = Math.random): string {
  return `${prefix}_${Math.floor(rng() * 1e9).toString(36)}_${Date.now().toString(36)}`;
}

export function createDeckEntry(symbolId: SymbolId, rng: RngFn = Math.random): DeckEntry {
  const def = SYMBOLS[symbolId];
  return {
    uid: createUid("sym", rng),
    symbolId,
    permanentBonus: 0,
    countdown: def.initialCountdown ?? 0,
  };
}

export function getMaxSpinsForStage(baseQuota: number, items: ItemId[]): number {
  return baseQuota + (items.includes("item_hourglass") ? 1 : 0);
}

export function getEffectiveSpinCost(baseCost: number, items: ItemId[], currentGold: number): number {
  if (items.includes("item_gear")) return 0;
  if (currentGold <= 0) return 0;
  return baseCost;
}

function isResourceSymbol(id: SymbolId): boolean {
  return (
    id === "sym_forest" ||
    id === "sym_ancient_forest" ||
    id === "sym_quarry" ||
    id === "sym_mana" ||
    id === "sym_coin"
  );
}

function getNeighbors(idx: number, orthogonalOnly = false): number[] {
  const r = Math.floor(idx / GRID_COLS);
  const c = idx % GRID_COLS;
  const out: number[] = [];
  for (let dr = -1; dr <= 1; dr++) {
    for (let dc = -1; dc <= 1; dc++) {
      if (dr === 0 && dc === 0) continue;
      if (orthogonalOnly && Math.abs(dr) + Math.abs(dc) !== 1) continue;
      const nr = r + dr;
      const nc = c + dc;
      if (nr >= 0 && nr < GRID_ROWS && nc >= 0 && nc < GRID_COLS) {
        out.push(nr * GRID_COLS + nc);
      }
    }
  }
  return out;
}

export function createEmptyGrid(): SlotCell[] {
  return Array.from({ length: GRID_SIZE }, (_, index) => ({
    index,
    deckUid: null,
    symbolId: null,
    gold: 0,
    wood: 0,
    stone: 0,
    mana: 0,
    permanentBonus: 0,
    countdown: 0,
    multipliedCorner: false,
    locked: false,
    breakdown: [],
  }));
}

export function generatePostSpinChoices(stageNumber: number, rng: RngFn = Math.random): SymbolId[] {
  const weighted: SymbolId[] = [];
  for (const sym of SYMBOL_LIST) {
    if (sym.notDraftable) continue;
    let weight = 3;
    if (stageNumber <= 2) {
      weight = sym.rarity === "C" ? 5 : sym.rarity === "U" ? 3 : 1;
    } else if (stageNumber <= 4) {
      weight = sym.rarity === "C" ? 3 : sym.rarity === "U" ? 4 : 2;
    } else {
      weight = sym.rarity === "C" ? 2 : sym.rarity === "U" ? 4 : 3;
    }
    for (let i = 0; i < weight; i++) weighted.push(sym.id);
  }
  const shuffled = [...weighted].sort(() => rng() - 0.5);
  const picked: SymbolId[] = [];
  for (const id of shuffled) {
    if (picked.length >= 3) break;
    if (!picked.includes(id)) picked.push(id);
  }
  return picked;
}

export interface SpinContext {
  deck: DeckEntry[];
  items: ItemId[];
  lockedIndices: number[];
  prevGrid: SlotCell[] | null;
  baseSpinCost: number;
  currentGold: number;
  spinsCompletedInStage: number;
  maxSpinsInStage: number;
  totalSpinsRun: number;
  placedTowerCount: number;
  benchCount: number;
  maxBench: number;
  rng?: RngFn;
}

export function resolveSpin(ctx: SpinContext): {
  result: SpinResult;
  nextDeck: DeckEntry[];
} {
  const rng = ctx.rng ?? Math.random;
  const hasGear = ctx.items.includes("item_gear");
  const hasSeal = ctx.items.includes("item_seal");
  const hasMagnet = ctx.items.includes("item_magnet");
  const hasLedger = ctx.items.includes("item_ledger");
  const hasBlueprint = ctx.items.includes("item_blueprint");
  const hasHorn = ctx.items.includes("item_horn");
  const hasInsurance = ctx.items.includes("item_insurance");
  const hasConveyor = ctx.items.includes("item_conveyor");
  const hasFurnace = ctx.items.includes("item_furnace");
  const hasGuild = ctx.items.includes("item_guild");
  const hasDice = ctx.items.includes("item_dice");

  const effectiveCost = getEffectiveSpinCost(ctx.baseSpinCost, ctx.items, ctx.currentGold);
  const grid = createEmptyGrid();

  const usedDeckUids = new Set<string>();
  const occupiedIndices = new Set<number>();

  // Keep locked cells if Silver Dice is owned
  if (hasDice && ctx.prevGrid) {
    for (const idx of ctx.lockedIndices.slice(0, 2)) {
      if (idx >= 0 && idx < GRID_SIZE) {
        const prev = ctx.prevGrid[idx];
        if (prev && prev.symbolId && prev.deckUid) {
          const entry = ctx.deck.find((d) => d.uid === prev.deckUid);
          if (entry) {
            grid[idx] = {
              index: idx,
              deckUid: entry.uid,
              symbolId: entry.symbolId,
              gold: 0,
              wood: 0,
              stone: 0,
              mana: 0,
              permanentBonus: entry.permanentBonus,
              countdown: entry.countdown,
              multipliedCorner: false,
              locked: true,
              breakdown: ["Khóa ô bằng Xúc Xắc Bạc (giữ vị trí)"],
            };
            usedDeckUids.add(entry.uid);
            occupiedIndices.add(idx);
          }
        }
      }
    }
  }

  // Build weighted selection pool from remaining deck
  const remainingDeck = ctx.deck.filter((d) => !usedDeckUids.has(d.uid));
  const weightedPool: DeckEntry[] = [];
  for (const d of remainingDeck) {
    weightedPool.push(d);
    const def = SYMBOLS[d.symbolId];
    if (hasBlueprint && (def.dropsTowerId || def.dropsRandomHero)) {
      weightedPool.push(d);
    }
  }

  const pickedEntries: DeckEntry[] = [];
  const pickedUids = new Set<string>();
  const availableSlotsCount = GRID_SIZE - occupiedIndices.size;

  const shuffledPool = [...weightedPool].sort(() => rng() - 0.5);
  for (const d of shuffledPool) {
    if (pickedEntries.length >= availableSlotsCount) break;
    if (pickedUids.has(d.uid)) continue;
    pickedUids.add(d.uid);
    pickedEntries.push(d);
  }

  const emptyIndices = Array.from({ length: GRID_SIZE }, (_, i) => i)
    .filter((i) => !occupiedIndices.has(i))
    .sort(() => rng() - 0.5);

  const assignToCell = (slotIdx: number, entry: DeckEntry) => {
    occupiedIndices.add(slotIdx);
    grid[slotIdx] = {
      index: slotIdx,
      deckUid: entry.uid,
      symbolId: entry.symbolId,
      gold: 0,
      wood: 0,
      stone: 0,
      mana: 0,
      permanentBonus: entry.permanentBonus,
      countdown: entry.countdown,
      multipliedCorner: false,
      locked: false,
      breakdown: [],
    };
  };

  if (hasMagnet) {
    const quarries = pickedEntries.filter((e) => e.symbolId === "sym_quarry");
    const smiths = pickedEntries.filter((e) => e.symbolId === "sym_blacksmith");
    const others = pickedEntries.filter((e) => e.symbolId !== "sym_quarry" && e.symbolId !== "sym_blacksmith");

    for (const q of quarries) {
      const idx = emptyIndices.pop();
      if (idx !== undefined) assignToCell(idx, q);
    }
    for (const sm of smiths) {
      let chosen: number | undefined;
      if (rng() < 0.7) {
        const quarryNeighbors = emptyIndices.filter((ei) =>
          getNeighbors(ei).some((ni) => grid[ni].symbolId === "sym_quarry"),
        );
        if (quarryNeighbors.length > 0) {
          chosen = quarryNeighbors[Math.floor(rng() * quarryNeighbors.length)];
          emptyIndices.splice(emptyIndices.indexOf(chosen), 1);
        }
      }
      if (chosen === undefined) chosen = emptyIndices.pop();
      if (chosen !== undefined) assignToCell(chosen, sm);
    }
    for (const o of others) {
      const idx = emptyIndices.pop();
      if (idx !== undefined) assignToCell(idx, o);
    }
  } else {
    for (const entry of pickedEntries) {
      const idx = emptyIndices.pop();
      if (idx !== undefined) assignToCell(idx, entry);
    }
  }

  // Pass 1: Base yields + accumulated permanentBonus
  const pushBreakdown = (cell: SlotCell, line: string) => {
    if (!cell.breakdown) cell.breakdown = [];
    cell.breakdown.push(line);
  };

  for (let i = 0; i < GRID_SIZE; i++) {
    const cell = grid[i];
    if (!cell.symbolId) continue;
    const def = SYMBOLS[cell.symbolId];
    cell.gold = def.baseGold + cell.permanentBonus;
    cell.wood = def.baseWood;
    cell.stone = def.baseStone;
    cell.mana = def.baseMana;

    const baseParts: string[] = [];
    if (def.baseGold > 0) baseParts.push(`+${def.baseGold}G`);
    if (def.baseWood > 0) baseParts.push(`+${def.baseWood} Gỗ`);
    if (def.baseStone > 0) baseParts.push(`+${def.baseStone} Đá`);
    if (def.baseMana > 0) baseParts.push(`+${def.baseMana} Mana`);
    if (baseParts.length > 0) {
      pushBreakdown(cell, `Nền: ${baseParts.join(", ")}`);
    }
    if (cell.permanentBonus > 0) {
      pushBreakdown(cell, `Tích lũy vĩnh viễn: +${cell.permanentBonus}G`);
    }

    if (hasGuild && (cell.symbolId === "sym_merchant" || cell.symbolId === "sym_treasury")) {
      cell.gold += 3;
      pushBreakdown(cell, "Thương Hội Liên Minh: +3G");
    }
  }

  const destroyedUids = new Set<string>();
  const transformedMap = new Map<string, SymbolId>();
  const permanentAddMap = new Map<string, number>();
  const countdownUpdates = new Map<string, number>();
  const spawnedSymbols: SymbolId[] = [];
  const events: SpinEvent[] = [];
  const links: SynergyLink[] = [];

  const pushLink = (aIdx: number, bIdx: number, label: string) => {
    links.push({
      from: [aIdx % GRID_COLS, Math.floor(aIdx / GRID_COLS)],
      to: [bIdx % GRID_COLS, Math.floor(bIdx / GRID_COLS)],
      label,
    });
  };

  const addPermanent = (uid: string | null, amount: number) => {
    if (!uid || amount <= 0) return;
    permanentAddMap.set(uid, (permanentAddMap.get(uid) ?? 0) + amount);
  };

  // Pass 2: Adjacent 8-direction Destroy, Permanent Scaling & Synergies
  for (let i = 0; i < GRID_SIZE; i++) {
    const cell = grid[i];
    if (!cell.symbolId || (cell.deckUid && destroyedUids.has(cell.deckUid))) continue;
    const neighbors = getNeighbors(i, false);

    if (cell.symbolId === "sym_blacksmith") {
      for (const ni of neighbors) {
        const nb = grid[ni];
        if (!nb.symbolId || (nb.deckUid && destroyedUids.has(nb.deckUid))) continue;

        if (nb.symbolId === "sym_quarry" && nb.deckUid) {
          destroyedUids.add(nb.deckUid);
          nb.destroyed = true;
          nb.badge = "💥";
          cell.stone += 3;
          cell.gold += 5;
          cell.permanentBonus += 1;
          addPermanent(cell.deckUid, 1);
          pushBreakdown(cell, "Đập Quặng Đá kề: +3 Đá, +5G (+1G vĩnh viễn)");
          pushBreakdown(nb, "Bị Thợ Rèn đập vỡ");
          pushLink(i, ni, "💥+5G/+1P");
          events.push({
            kind: "destroy",
            message: "⚒️ Thợ Rèn đập Quặng Đá (+3 Đá +5G, Thợ Rèn +1G vĩnh viễn!)",
            cellIndex: ni,
          });
        } else if (nb.symbolId === "sym_mana" && nb.deckUid) {
          destroyedUids.add(nb.deckUid);
          nb.destroyed = true;
          nb.badge = "💥";
          cell.mana += 3;
          cell.gold += 6;
          cell.permanentBonus += 2;
          addPermanent(cell.deckUid, 2);
          pushBreakdown(cell, "Rèn Mạch Mana kề: +3 Mana, +6G (+2G vĩnh viễn)");
          pushBreakdown(nb, "Bị Thợ Rèn rèn vỡ");
          pushLink(i, ni, "💥+6G/+2P");
          events.push({
            kind: "destroy",
            message: "⚒️ Thợ Rèn rèn Mạch Mana (+3 Mana +6G, Thợ Rèn +2G vĩnh viễn!)",
            cellIndex: ni,
          });
        } else if (nb.symbolId === "sym_coin") {
          nb.gold *= 2;
          pushBreakdown(nb, "Thợ Rèn kề: ×2 Vàng");
          pushBreakdown(cell, "Nhân ×2 Xu Vàng kề");
          pushLink(i, ni, "×2G");
        }
      }
    } else if (cell.symbolId === "sym_key") {
      const chestNi = neighbors.find((ni) => {
        const nb = grid[ni];
        return nb.symbolId === "sym_chest" && nb.deckUid && !destroyedUids.has(nb.deckUid);
      });
      if (chestNi !== undefined && cell.deckUid) {
        const chestCell = grid[chestNi];
        destroyedUids.add(cell.deckUid);
        destroyedUids.add(chestCell.deckUid!);
        cell.destroyed = true;
        chestCell.destroyed = true;
        cell.badge = "🔑";
        chestCell.badge = "💥";
        cell.gold += 22;
        pushBreakdown(cell, "Mở Hòm Châu Báu: +22G (tự hủy cả 2)");
        pushBreakdown(chestCell, "Được Chìa Khóa mở (+22G)");
        pushLink(i, chestNi, "🔑+22G!");
        events.push({
          kind: "destroy",
          message: "🔑 Chìa Khóa mở Hòm Châu Báu (+22G)!",
          cellIndex: chestNi,
        });
      }
    } else if (cell.symbolId === "sym_chest") {
      const smithNi = neighbors.find((ni) => grid[ni].symbolId === "sym_blacksmith");
      if (smithNi !== undefined && cell.deckUid) {
        destroyedUids.add(cell.deckUid);
        cell.destroyed = true;
        cell.badge = "💥";
        cell.gold += 22;
        pushBreakdown(cell, "Thợ Rèn phá Hòm: +22G (tự hủy)");
        pushLink(i, smithNi, "💥+22G!");
        events.push({
          kind: "destroy",
          message: "📦 Thợ Rèn phá Hòm Châu Báu (+22G)!",
          cellIndex: i,
        });
      }
    } else if (cell.symbolId === "sym_lumberjack") {
      for (const ni of neighbors) {
        const nb = grid[ni];
        if (nb.symbolId === "sym_forest") {
          cell.wood += 1;
          cell.gold += 1;
          pushBreakdown(cell, "Khu Rừng kề: +1 Gỗ, +1G");
          pushLink(i, ni, "+1Gỗ+1G");
        } else if (nb.symbolId === "sym_ancient_forest") {
          cell.wood += 2;
          cell.gold += 3;
          pushBreakdown(cell, "Rừng Cổ Thụ kề: +2 Gỗ, +3G");
          pushLink(i, ni, "+2Gỗ+3G");
        }
      }
    } else if (cell.symbolId === "sym_arcanist") {
      for (const ni of neighbors) {
        const nb = grid[ni];
        if (nb.symbolId === "sym_mana" && (!nb.deckUid || !destroyedUids.has(nb.deckUid))) {
          nb.mana *= 2;
          cell.gold += 2;
          pushBreakdown(nb, "Pháp Sư Khoáng kề: ×2 Mana");
          pushBreakdown(cell, "Khuếch đại Mạch Mana kề: +2G");
          pushLink(i, ni, "×2💎+2G");
        }
      }
    } else if (cell.symbolId === "sym_merchant") {
      const seenTypes = new Set<SymbolId>();
      for (const ni of neighbors) {
        const sid = grid[ni].symbolId;
        if (sid && isResourceSymbol(sid) && !seenTypes.has(sid)) {
          seenTypes.add(sid);
          cell.gold += 2;
          pushBreakdown(cell, `Tài nguyên kề (${SYMBOLS[sid].name}): +2G`);
          pushLink(i, ni, "+2G");
        }
      }
    } else if (cell.symbolId === "sym_treasury") {
      for (const ni of getNeighbors(i, true)) {
        const nb = grid[ni];
        if (nb.symbolId && nb.gold > 0) {
          nb.gold *= 2;
          pushBreakdown(nb, "Kho Bạc Thành trực giao: ×2 Vàng");
          pushBreakdown(cell, `Nhân ×2 Vàng ô trực giao (${SYMBOLS[nb.symbolId].name})`);
          pushLink(i, ni, "×2G");
        }
      }
    } else if (cell.symbolId === "sym_workshop") {
      const forestN = neighbors.find(
        (ni) => grid[ni].symbolId === "sym_forest" || grid[ni].symbolId === "sym_ancient_forest",
      );
      const quarryN = neighbors.find(
        (ni) => grid[ni].symbolId === "sym_quarry" && (!grid[ni].deckUid || !destroyedUids.has(grid[ni].deckUid!)),
      );
      if (forestN !== undefined && quarryN !== undefined) {
        cell.gold += 10;
        pushBreakdown(cell, "Kề Rừng + Quặng Đá: +10G & đúc +1 Xu Vàng");
        pushLink(i, forestN, "+10G!");
        if (ctx.deck.length + spawnedSymbols.length < GRID_SIZE) {
          spawnedSymbols.push("sym_coin");
          events.push({
            kind: "spawn",
            message: "🛠️ Xưởng Chế Tác đúc thêm +1 Đồng Xu Vàng vào Deck!",
            cellIndex: i,
          });
        }
      }
    } else if (cell.symbolId === "sym_tax_collector") {
      cell.gold += ctx.placedTowerCount;
      pushBreakdown(cell, `Thuế từ ${ctx.placedTowerCount} Trụ trên sân: +${ctx.placedTowerCount}G`);
    }
  }

  // Pass 3: Countdown, Transform, Hatch-to-Bench & Spawner
  const benchDrops: BenchCard[] = [];
  for (let i = 0; i < GRID_SIZE; i++) {
    const cell = grid[i];
    if (!cell.symbolId || !cell.deckUid || destroyedUids.has(cell.deckUid)) continue;
    const def = SYMBOLS[cell.symbolId];
    if (!def.initialCountdown) continue;

    const nextCd = Math.max(0, cell.countdown - 1);
    cell.countdown = nextCd;

    if (nextCd === 0) {
      if (def.transformsInto) {
        transformedMap.set(cell.deckUid, def.transformsInto);
        countdownUpdates.set(cell.deckUid, 0);
        cell.transformed = true;
        cell.badge = "✨";
        pushBreakdown(cell, `Hết đếm ngược → biến thành ${SYMBOLS[def.transformsInto].name}`);
        events.push({
          kind: "transform",
          message: `🌱 ${def.name} lớn thành ${SYMBOLS[def.transformsInto].name}!`,
          cellIndex: i,
        });
      } else if (cell.symbolId === "sym_mine") {
        countdownUpdates.set(cell.deckUid, def.initialCountdown);
        cell.countdown = def.initialCountdown;
        if (ctx.deck.length + spawnedSymbols.length < GRID_SIZE) {
          spawnedSymbols.push("sym_quarry");
          cell.badge = "⛏️";
          pushBreakdown(cell, "Hết đếm ngược → đào thêm +1 Quặng Đá vào Deck");
          events.push({
            kind: "spawn",
            message: "⛏️ Mỏ Đá Sâu đào thêm +1 Quặng Đá vào Deck!",
            cellIndex: i,
          });
        }
      } else if (def.isHatchable) {
        destroyedUids.add(cell.deckUid);
        cell.destroyed = true;
        cell.badge = "🐣";
        if (def.dropsTowerId) {
          if (def.dropsTowerId === "dragon_spire") {
            cell.gold += 4;
            pushBreakdown(cell, "Thưởng nở Hỏa Long: +4G");
          }
          pushBreakdown(cell, "Nở thành công → rơi Trụ vào Bench & rời Deck");
          benchDrops.push({
            uid: createUid("card", rng),
            kind: "TOWER",
            towerId: def.dropsTowerId as TowerId,
            star: 1,
            gems: [],
          });
          events.push({
            kind: "hatch",
            message: `🥚 ${def.name} đã nở → nhận Trụ vào Bench!`,
            cellIndex: i,
          });
        } else if (def.dropsRandomHero) {
          const heroIds = Object.keys(HEROES) as HeroId[];
          const pickedHero = heroIds[Math.floor(rng() * heroIds.length)];
          pushBreakdown(cell, `Nở thành công → triệu hồi ${HEROES[pickedHero].name} ★1 vào Bench & rời Deck`);
          benchDrops.push({
            uid: createUid("card", rng),
            kind: "HERO",
            heroId: pickedHero,
            star: 1,
            gems: [],
          });
          events.push({
            kind: "hatch",
            message: `⚔️ ${def.name} hoàn tất → ${HEROES[pickedHero].name} ★1 vào Bench!`,
            cellIndex: i,
          });
        }
      }
    } else {
      countdownUpdates.set(cell.deckUid, nextCd);
      pushBreakdown(cell, `Đếm ngược còn ⏳${nextCd} lượt`);
    }
  }

  // Pass 4: 4-Corner multiplier & Totals
  let cornerHitCount = 0;
  let guildBonusCount = 0;
  for (let i = 0; i < GRID_SIZE; i++) {
    const cell = grid[i];
    if (!cell.symbolId) continue;
    if (hasGuild && (cell.symbolId === "sym_merchant" || cell.symbolId === "sym_treasury")) {
      guildBonusCount++;
    }
    if (hasSeal && CORNER_INDICES.has(i)) {
      cell.gold *= 2;
      cell.wood *= 2;
      cell.stone *= 2;
      cell.mana *= 2;
      cell.multipliedCorner = true;
      cornerHitCount++;
      pushBreakdown(cell, "Con Dấu Thành Chủ (ô góc): ×2 toàn bộ");
    }
  }

  // Summoning Horn: every 4th spin guarantees at least 1 Hero card drop
  const nextRunSpins = ctx.totalSpinsRun + 1;
  let hornTriggered = false;
  if (hasHorn && nextRunSpins % 4 === 0 && !benchDrops.some((b) => b.kind === "HERO")) {
    hornTriggered = true;
    const heroIds = Object.keys(HEROES) as HeroId[];
    const pickedHero = heroIds[Math.floor(rng() * heroIds.length)];
    benchDrops.push({
      uid: createUid("card", rng),
      kind: "HERO",
      heroId: pickedHero,
      star: 1,
      gems: [],
    });
    events.push({
      kind: "hatch",
      message: `🎺 Kèn Triệu Tập gọi ${HEROES[pickedHero].name} ★1 vào Bench!`,
    });
  }

  // Build updated persistent Deck
  const nextDeck: DeckEntry[] = [];
  for (const d of ctx.deck) {
    if (destroyedUids.has(d.uid)) continue;
    const newSym = transformedMap.get(d.uid) ?? d.symbolId;
    const newPerm = d.permanentBonus + (permanentAddMap.get(d.uid) ?? 0);
    const newCd = countdownUpdates.has(d.uid) ? countdownUpdates.get(d.uid)! : d.countdown;
    nextDeck.push({
      uid: d.uid,
      symbolId: newSym,
      permanentBonus: newPerm,
      countdown: newCd,
    });
  }
  for (const sid of spawnedSymbols) {
    nextDeck.push(createDeckEntry(sid, rng));
  }

  let gold = 0;
  let wood = 0;
  let stone = 0;
  let mana = 0;
  let emptyCount = 0;

  for (const cell of grid) {
    if (!cell.symbolId) {
      emptyCount++;
    } else {
      gold += cell.gold;
      wood += cell.wood;
      stone += cell.stone;
      mana += cell.mana;
    }
  }

  if (hasGear) gold += 1;
  if (hasInsurance) gold += emptyCount;

  let conveyorBonus = 0;
  if (hasConveyor) {
    for (let r = 0; r < GRID_ROWS; r++) {
      for (let c = 0; c <= 2; c++) {
        const a = grid[r * GRID_COLS + c].symbolId;
        const b = grid[r * GRID_COLS + c + 1].symbolId;
        const d = grid[r * GRID_COLS + c + 2].symbolId;
        if (a && a === b && b === d) {
          conveyorBonus += 12;
          break;
        }
      }
    }
    gold += conveyorBonus;
  }

  if (hasFurnace && wood + stone + mana >= 10) {
    gold += 6;
  }

  const newStageSpins = ctx.spinsCompletedInStage + 1;
  let ledgerDoubled = false;
  if (hasLedger && newStageSpins === ctx.maxSpinsInStage) {
    gold *= 2;
    ledgerDoubled = true;
  }

  const freeSlots = Math.max(0, ctx.maxBench - ctx.benchCount);
  const keptDrops = benchDrops.slice(0, freeSlots);
  const overflowCount = benchDrops.length - keptDrops.length;
  const refundGold = overflowCount * 10;
  gold += refundGold;

  const totalMats = wood + stone + mana;
  const lockedCount = grid.filter((c) => c.locked).length;
  const itemImpacts: { itemId: ItemId; label: string }[] = ctx.items.map((itemId) => {
    switch (itemId) {
      case "item_gear":
        return { itemId, label: "Spin miễn phí (0G) & hoàn +1G" };
      case "item_seal":
        return { itemId, label: `Nhân ×2 cho ${cornerHitCount} ô góc có Symbol` };
      case "item_magnet":
        return { itemId, label: "Tăng 70% xếp Thợ Rèn cạnh Quặng Đá (Pass 0)" };
      case "item_ledger":
        return {
          itemId,
          label: ledgerDoubled
            ? "ĐÃ KÍCH HOẠT: ×2 tổng Vàng ở lượt cuối!"
            : `Chờ lượt cuối Kỳ (${newStageSpins}/${ctx.maxSpinsInStage})`,
        };
      case "item_blueprint":
        return { itemId, label: "Gấp đôi tỉ lệ bốc Trứng Trụ & Lệnh Hero (Pass 0)" };
      case "item_horn":
        return {
          itemId,
          label: hornTriggered
            ? "ĐÃ KÍCH: Triệu hồi 1 Hero ★1 vào Bench!"
            : `Còn ${4 - (nextRunSpins % 4)} lượt spin tới triệu hồi Hero`,
        };
      case "item_insurance":
        return { itemId, label: `+${emptyCount}G từ ${emptyCount} ô Trống trên lưới 4×5` };
      case "item_conveyor":
        return { itemId, label: `+${conveyorBonus}G từ hàng 3 ô giống nhau liền kề` };
      case "item_furnace":
        return {
          itemId,
          label:
            totalMats >= 10
              ? `ĐÃ KÍCH: +6G (tổng tài nguyên ${totalMats} ≥ 10)`
              : `Chưa kích (tổng tài nguyên ${totalMats}/10)`,
        };
      case "item_hourglass":
        return { itemId, label: "Mở rộng trần +1 lượt Spin tối đa mỗi Kỳ" };
      case "item_guild":
        return { itemId, label: `+${guildBonusCount * 3}G (+3G cho ${guildBonusCount} Thương Gia/Kho Bạc)` };
      case "item_dice":
        return { itemId, label: `Đang khóa ${lockedCount}/2 ô giữ vị trí sang lượt kế` };
    }
  });

  const parts = [`+${gold}G`, `+${wood} Gỗ`, `+${stone} Đá`, `+${mana} Mana`];
  if (keptDrops.length > 0) parts.push(`+${keptDrops.length} Thẻ Bench`);
  if (ledgerDoubled) parts.push("Sổ Cái ×2G!");

  return {
    result: {
      grid,
      gold,
      wood,
      stone,
      mana,
      links: links.slice(0, 8),
      events: events.slice(0, 4),
      benchDrops: keptDrops,
      effectiveCost,
      ledgerDoubled,
      refundGold,
      summary: parts.join(" · "),
      itemImpacts,
    },
    nextDeck,
  };
}
