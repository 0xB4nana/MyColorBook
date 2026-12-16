import { ENEMIES, HEROES, TOWERS } from "../data/factions/fantasy_aethel";
import { findReaction } from "../data/shared/elements";
import {
  ActiveEnemy,
  ActiveSoldier,
  ChainArc,
  DamageType,
  EnemyId,
  FireZone,
  FloatingText,
  GemElement,
  HeroId,
  PlacedHero,
  PlacedTower,
  Projectile,
  StageDef,
  StarLevel,
  TowerId,
} from "../data/types";
import { createUid } from "./slotEngine";

export const MAP_WIDTH = 840;
export const MAP_HEIGHT = 440;

export const PATH_WAYPOINTS: { x: number; y: number }[] = [
  { x: 52, y: 102 },
  { x: 205, y: 102 },
  { x: 265, y: 180 },
  { x: 215, y: 318 },
  { x: 420, y: 332 },
  { x: 485, y: 222 },
  { x: 655, y: 222 },
  { x: 752, y: 222 },
];

export interface BuildPlot {
  id: number;
  x: number;
  y: number;
}

export const BUILD_PLOTS: BuildPlot[] = [
  { id: 0, x: 145, y: 58 },
  { id: 1, x: 145, y: 162 },
  { id: 2, x: 318, y: 132 },
  { id: 3, x: 158, y: 258 },
  { id: 4, x: 342, y: 242 },
  { id: 5, x: 312, y: 386 },
  { id: 6, x: 446, y: 152 },
  { id: 7, x: 468, y: 292 },
  { id: 8, x: 652, y: 142 },
  { id: 9, x: 652, y: 300 },
];

export interface SpawnQueueItem {
  enemyId: EnemyId;
  spawnAt: number;
}

export interface TDSimulation {
  towers: PlacedTower[];
  heroes: PlacedHero[];
  soldiers: ActiveSoldier[];
  enemies: ActiveEnemy[];
  projectiles: Projectile[];
  fireZones: FireZone[];
  chainArcs: ChainArc[];
  floatingTexts: FloatingText[];
  spawnQueue: SpawnQueueItem[];
  waveElapsed: number;
  hpMult: number;
  cityHp: number;
  maxCityHp: number;
  goldEarned: number;
  nextFloatId: number;
  events: string[];
  sfxEvents: ("attack_arrow" | "attack_cannon" | "attack_magic" | "reaction_proc" | "coin_drop" | "hero_skill")[];
}

export function getStarMultiplier(star: StarLevel): number {
  if (star === 1) return 1.0;
  if (star === 2) return 1.75;
  return 2.8;
}

export function samplePath(t: number): { x: number; y: number } {
  const clamped = Math.max(0, Math.min(0.9999, t));
  const scaled = clamped * (PATH_WAYPOINTS.length - 1);
  const idx = Math.floor(scaled);
  const frac = scaled - idx;
  const a = PATH_WAYPOINTS[idx];
  const b = PATH_WAYPOINTS[Math.min(PATH_WAYPOINTS.length - 1, idx + 1)];
  return {
    x: a.x + (b.x - a.x) * frac,
    y: a.y + (b.y - a.y) * frac,
  };
}

export function getPathLength(): number {
  let len = 0;
  for (let i = 0; i < PATH_WAYPOINTS.length - 1; i++) {
    len += Math.hypot(PATH_WAYPOINTS[i + 1].x - PATH_WAYPOINTS[i].x, PATH_WAYPOINTS[i + 1].y - PATH_WAYPOINTS[i].y);
  }
  return len;
}

const TOTAL_PATH_LEN = getPathLength();

export function calculateDamage(
  rawAtk: number,
  damageType: DamageType,
  armor: number,
  magicRes: number,
  elementMult = 1.0,
  isCrit = false,
): number {
  const critMult = isCrit ? 1.6 : 1.0;
  if (damageType === "TRUE") {
    return Math.max(1, Math.round(rawAtk * elementMult * critMult));
  }
  const resist = damageType === "PHYS" ? Math.max(0, armor) : Math.max(0, magicRes);
  const mitigation = 100 / (100 + resist);
  return Math.max(1, Math.round(rawAtk * mitigation * elementMult * critMult));
}

export function getElementCounterMult(gems: GemElement[], enemy: ActiveEnemy): number {
  let mult = 1.0;
  for (const gem of gems) {
    if (gem === "FIRE") {
      if (enemy.enemyId === "goblin" || enemy.enemyId === "rebel") mult *= 1.25;
      else if (enemy.enemyId === "boss_dragon") mult *= 0.85;
    } else if (gem === "ICE") {
      if (enemy.enemyId === "goblin" || enemy.enemyId === "battering_ram") mult *= 1.25;
    } else if (gem === "LIGHTNING") {
      if (enemy.flying || enemy.enemyId === "iron_knight") mult *= 1.25;
      else if (enemy.enemyId === "dark_mage") mult *= 0.85;
    } else if (gem === "POISON") {
      if (enemy.isBoss || enemy.enemyId === "iron_knight" || enemy.enemyId === "battering_ram") mult *= 1.25;
    } else if (gem === "LIGHT") {
      if (enemy.enemyId === "dark_mage" || enemy.isBoss) mult *= 1.25;
    }
  }
  return mult;
}

export function createInitialSimulation(starterHeroId: HeroId): TDSimulation {
  const hDef = HEROES[starterHeroId];
  return {
    towers: [],
    heroes: [
      {
        uid: createUid("hero"),
        heroId: starterHeroId,
        star: 1,
        gems: [],
        x: 565,
        y: 222,
        rallyX: 565,
        rallyY: 222,
        hp: hDef.hp,
        maxHp: hDef.hp,
        downedTimer: 0,
        attackCooldown: 0,
        skillCooldown: 0,
        invulnTimer: 0,
      },
    ],
    soldiers: [],
    enemies: [],
    projectiles: [],
    fireZones: [],
    chainArcs: [],
    floatingTexts: [],
    spawnQueue: [],
    waveElapsed: 0,
    hpMult: 1,
    cityHp: 20,
    maxCityHp: 20,
    goldEarned: 0,
    nextFloatId: 1,
    events: [],
    sfxEvents: [],
  };
}

export function buildSoldiersForTower(tower: PlacedTower): ActiveSoldier[] {
  const def = TOWERS[tower.towerId];
  const st = def.stars[tower.star - 1];
  if (!st.soldierCount) return [];
  const plot = BUILD_PLOTS.find((p) => p.id === tower.plotId);
  if (!plot) return [];

  // Snap rally near closest path point
  let bestT = 0.5;
  let bestDist = Infinity;
  for (let i = 0; i <= 40; i++) {
    const t = i / 40;
    const pt = samplePath(t);
    const d = Math.hypot(pt.x - plot.x, pt.y - plot.y);
    if (d < bestDist) {
      bestDist = d;
      bestT = t;
    }
  }
  const anchor = samplePath(bestT);
  const count = st.soldierCount;
  const soldiers: ActiveSoldier[] = [];
  for (let i = 0; i < count; i++) {
    const offset = (i - (count - 1) / 2) * 18;
    soldiers.push({
      uid: createUid("sol"),
      towerUid: tower.uid,
      x: anchor.x + offset,
      y: anchor.y + (i % 2 === 0 ? -6 : 6),
      homeX: anchor.x + offset,
      homeY: anchor.y + (i % 2 === 0 ? -6 : 6),
      hp: st.soldierHp ?? 70,
      maxHp: st.soldierHp ?? 70,
      atk: st.soldierAtk ?? 8,
      armor: st.soldierArmor ?? 15,
      respawnTimer: 0,
      attackCooldown: 0,
      reflectRatio: tower.towerId === "barracks" && tower.star === 3 ? 0.2 : 0,
    });
  }
  return soldiers;
}

export function syncBarracksSoldiers(sim: TDSimulation): void {
  const validTowerUids = new Set(sim.towers.map((t) => t.uid));
  sim.soldiers = sim.soldiers.filter((s) => validTowerUids.has(s.towerUid));
  for (const t of sim.towers) {
    const st = TOWERS[t.towerId].stars[t.star - 1];
    if (!st.soldierCount) continue;
    const existing = sim.soldiers.filter((s) => s.towerUid === t.uid);
    if (existing.length !== st.soldierCount) {
      sim.soldiers = sim.soldiers.filter((s) => s.towerUid !== t.uid);
      sim.soldiers.push(...buildSoldiersForTower(t));
    }
  }
}

export function buildSpawnQueue(stage: StageDef): SpawnQueueItem[] {
  const queue: SpawnQueueItem[] = [];
  for (const entry of stage.entries) {
    const start = entry.delay ?? 0;
    for (let i = 0; i < entry.count; i++) {
      queue.push({
        enemyId: entry.enemyId,
        spawnAt: start + i * entry.interval,
      });
    }
  }
  queue.sort((a, b) => a.spawnAt - b.spawnAt);
  return queue;
}

export function spawnEnemy(enemyId: EnemyId, hpMult: number): ActiveEnemy {
  const def = ENEMIES[enemyId];
  const maxHp = Math.round(def.baseHp * (def.isBoss ? 1.0 : hpMult));
  const pos = samplePath(0);
  return {
    uid: createUid("foe"),
    enemyId,
    pathT: 0,
    x: pos.x,
    y: pos.y,
    hp: maxHp,
    maxHp,
    speed: def.speed,
    armor: def.armor,
    magicRes: def.magicRes,
    flying: def.flying,
    cityDamage: def.cityDamage,
    goldDrop: def.goldDrop,
    isBoss: Boolean(def.isBoss),
    engagedByUid: null,
    attackCooldown: 0,
    burnTimer: 0,
    burnDps: 0,
    slowTimer: 0,
    slowRatio: 0,
    freezeTimer: 0,
    frostStacks: 0,
    poisonTimer: 0,
    poisonArmorShred: 0,
    lightAntiHealTimer: 0,
    blindTimer: 0,
    stunTimer: 0,
    magicResShred: 0,
    reactionCooldown: 0,
    bountyGoldTimer: 0,
    bountyGoldAmount: 0,
    bossAbilityTimer: 9.0,
    healAuraTimer: 1.0,
  };
}

function addFloat(sim: TDSimulation, x: number, y: number, text: string, color: string): void {
  sim.floatingTexts.push({
    id: sim.nextFloatId++,
    x,
    y,
    text,
    color,
    life: 0.95,
  });
}

function awardEnemyKill(sim: TDSimulation, foe: ActiveEnemy, killerGems: GemElement[]): void {
  let gold = foe.goldDrop;
  // Tax Bastion aura
  for (const t of sim.towers) {
    if (t.towerId !== "tax_bastion") continue;
    const plot = BUILD_PLOTS.find((p) => p.id === t.plotId);
    if (!plot) continue;
    const range = TOWERS.tax_bastion.stars[t.star - 1].range;
    if (Math.hypot(foe.x - plot.x, foe.y - plot.y) <= range) {
      const mult = t.star === 1 ? 0.5 : t.star === 2 ? 0.75 : 1.0;
      gold += Math.round(foe.goldDrop * mult);
      break;
    }
  }
  if (killerGems.includes("LIGHT")) gold += 2;
  if (foe.freezeTimer > 0 && killerGems.includes("LIGHT") && killerGems.includes("ICE")) gold += 3;
  if (foe.bountyGoldTimer > 0) gold += foe.bountyGoldAmount;

  sim.goldEarned += gold;
  sim.sfxEvents.push("coin_drop");
  addFloat(sim, foe.x, foe.y - 12, `+${gold}G`, "#fde047");

  // Fire death explosion
  if (killerGems.includes("FIRE")) {
    for (const other of sim.enemies) {
      if (other.uid !== foe.uid && other.hp > 0 && Math.hypot(other.x - foe.x, other.y - foe.y) <= 45) {
        other.hp -= 8;
      }
    }
  }
}

export function applyHitToEnemy(
  sim: TDSimulation,
  foe: ActiveEnemy,
  baseAtk: number,
  damageType: DamageType,
  gems: GemElement[],
  isCrit: boolean,
  sourceTowerId?: TowerId,
): void {
  if (foe.hp <= 0) return;

  const effectiveArmor = foe.armor * Math.max(0.15, 1 - foe.poisonArmorShred);
  const effectiveMres = Math.max(0, foe.magicRes * (1 - foe.magicResShred));
  const elemMult = getElementCounterMult(gems, foe);
  const frozenBonus =
    foe.freezeTimer > 0 &&
    sim.towers.some((t) => t.towerId === "frost_obelisk" && t.star === 3)
      ? 1.3
      : 1.0;

  let dmg = calculateDamage(baseAtk, damageType, effectiveArmor, effectiveMres, elemMult * frozenBonus, isCrit);

  // Check 2-Gem Elemental Reaction (1.5s CD per target)
  if (gems.length >= 2 && foe.reactionCooldown <= 0) {
    const reaction = findReaction(gems[0], gems[1]);
    if (reaction) {
      foe.reactionCooldown = 1.5;
      sim.sfxEvents.push("reaction_proc");
      addFloat(sim, foe.x, foe.y - 22, reaction.name.split(" ")[0] + "!", reaction.color);

      if (reaction.id === "melt") {
        dmg = Math.round(dmg * 1.5);
        foe.slowTimer = 0;
      } else if (reaction.id === "superconduct") {
        for (const other of sim.enemies) {
          if (other.hp > 0 && Math.hypot(other.x - foe.x, other.y - foe.y) <= 75) {
            other.hp -= calculateDamage(baseAtk * 0.5, "MAGIC", other.armor, other.magicRes);
            other.poisonArmorShred = Math.max(other.poisonArmorShred, 0.4);
            other.slowTimer = Math.max(other.slowTimer, 3.0);
            other.slowRatio = Math.max(other.slowRatio, 0.25);
          }
        }
      } else if (reaction.id === "combustion") {
        for (const other of sim.enemies) {
          if (other.hp > 0 && Math.hypot(other.x - foe.x, other.y - foe.y) <= 75) {
            other.hp -= calculateDamage(baseAtk * 1.2, "MAGIC", other.armor, other.magicRes);
            other.poisonTimer = Math.max(other.poisonTimer, 4.0);
            other.poisonArmorShred = Math.max(other.poisonArmorShred, 0.3);
          }
        }
      } else if (reaction.id === "corrosive_arc") {
        foe.poisonArmorShred = Math.max(foe.poisonArmorShred, 0.3);
      } else if (reaction.id === "solar_flare") {
        dmg += Math.round(baseAtk * 0.45);
        foe.blindTimer = Math.max(foe.blindTimer, 3.0);
      } else if (reaction.id === "prism_freeze") {
        foe.freezeTimer = Math.max(foe.freezeTimer, foe.isBoss ? 0.6 : 1.4);
      }
    }
  }

  foe.hp -= dmg;
  if (isCrit) addFloat(sim, foe.x + 8, foe.y - 8, `${dmg}!`, "#fef08a");

  // Single-Gem effects
  for (const gem of gems) {
    if (gem === "FIRE") {
      foe.burnTimer = Math.max(foe.burnTimer, 3.0);
      foe.burnDps = Math.max(foe.burnDps, Math.round(baseAtk * 0.12));
    } else if (gem === "ICE") {
      foe.slowTimer = Math.max(foe.slowTimer, 2.5);
      foe.slowRatio = Math.max(foe.slowRatio, 0.35);
      foe.frostStacks += 1;
      if (foe.frostStacks >= 5) {
        foe.frostStacks = 0;
        foe.freezeTimer = Math.max(foe.freezeTimer, foe.isBoss ? 0.35 : 0.8);
      }
    } else if (gem === "POISON") {
      foe.poisonTimer = Math.max(foe.poisonTimer, 4.0);
      foe.poisonArmorShred = Math.max(foe.poisonArmorShred, 0.3);
    } else if (gem === "LIGHT") {
      foe.lightAntiHealTimer = Math.max(foe.lightAntiHealTimer, 4.0);
    }
  }

  if (sourceTowerId === "dragon_spire") {
    sim.fireZones.push({
      id: sim.nextFloatId++,
      x: foe.x,
      y: foe.y,
      radius: 42,
      dps: 10,
      timer: 3.0,
    });
  }

  if (foe.hp <= 0) {
    awardEnemyKill(sim, foe, gems);
  }
}

export function triggerHeroSkill(sim: TDSimulation, heroUid: string): boolean {
  const hero = sim.heroes.find((h) => h.uid === heroUid);
  if (!hero || hero.downedTimer > 0 || hero.skillCooldown > 0) return false;
  const def = HEROES[hero.heroId];
  const mult = getStarMultiplier(hero.star);
  hero.skillCooldown = def.skillCooldown;
  sim.sfxEvents.push("hero_skill");

  if (hero.heroId === "vanguard") {
    hero.invulnTimer = 3.0;
    addFloat(sim, hero.x, hero.y - 26, "KHIÊN HOÀNG GIA!", "#7dd3fc");
    for (const foe of sim.enemies) {
      if (foe.hp > 0 && Math.hypot(foe.x - hero.x, foe.y - hero.y) <= 90) {
        foe.stunTimer = Math.max(foe.stunTimer, foe.isBoss ? 0.5 : 1.5);
        applyHitToEnemy(sim, foe, def.atk * mult * 1.3, "PHYS", hero.gems, false);
      }
    }
  } else if (hero.heroId === "lyra") {
    addFloat(sim, hero.x, hero.y - 26, "MƯA TÊN!", "#86efac");
    const targets = sim.enemies
      .filter((e) => e.hp > 0)
      .sort((a, b) => Number(b.flying) - Number(a.flying))
      .slice(0, 6);
    for (let i = 0; i < Math.min(12, targets.length * 2); i++) {
      const t = targets[i % targets.length];
      if (t) applyHitToEnemy(sim, t, def.atk * mult * 0.75, "PHYS", hero.gems, false);
    }
  } else if (hero.heroId === "sol") {
    addFloat(sim, hero.x, hero.y - 26, "THIÊN THẠCH!", "#38bdf8");
    const anchor = sim.enemies[0] ?? { x: hero.x, y: hero.y };
    for (const foe of sim.enemies) {
      if (foe.hp > 0 && Math.hypot(foe.x - anchor.x, foe.y - anchor.y) <= 95) {
        foe.freezeTimer = Math.max(foe.freezeTimer, foe.isBoss ? 0.8 : 2.2);
        applyHitToEnemy(sim, foe, def.atk * mult * 2.2, "MAGIC", hero.gems, false);
      }
    }
  } else if (hero.heroId === "rogue") {
    addFloat(sim, hero.x, hero.y - 26, "ĐOẠT BẢO!", "#fde047");
    const target = sim.enemies.find((e) => e.hp > 0);
    if (target) {
      target.bountyGoldTimer = 3.0;
      target.bountyGoldAmount = hero.star === 3 ? 24 : 12;
      applyHitToEnemy(sim, target, def.atk * mult * 2.8, "PHYS", hero.gems, true);
    }
  }
  return true;
}

export function stepTD(sim: TDSimulation, rawDt: number, timeScale: number): void {
  const dt = Math.min(0.05, rawDt) * Math.max(0, timeScale);
  if (dt <= 0) return;

  sim.waveElapsed += dt;

  // 1. Spawn queued enemies
  while (sim.spawnQueue.length > 0 && sim.spawnQueue[0].spawnAt <= sim.waveElapsed) {
    const item = sim.spawnQueue.shift()!;
    sim.enemies.push(spawnEnemy(item.enemyId, sim.hpMult));
  }

  // 2. Fire zones DoT
  for (let i = sim.fireZones.length - 1; i >= 0; i--) {
    const z = sim.fireZones[i];
    z.timer -= dt;
    for (const foe of sim.enemies) {
      if (foe.hp > 0 && !foe.flying && Math.hypot(foe.x - z.x, foe.y - z.y) <= z.radius) {
        foe.hp -= z.dps * dt;
        if (foe.hp <= 0) awardEnemyKill(sim, foe, ["FIRE"]);
      }
    }
    if (z.timer <= 0) sim.fireZones.splice(i, 1);
  }

  // 3. Towers attack
  for (const t of sim.towers) {
    if (t.recoil > 0) t.recoil = Math.max(0, t.recoil - dt * 5);
    if (t.frozenTimer > 0) {
      t.frozenTimer = Math.max(0, t.frozenTimer - dt);
      continue;
    }
    const def = TOWERS[t.towerId];
    const st = def.stars[t.star - 1];
    if (def.id === "barracks" || def.id === "paladin_keep") {
      // Paladin Keep heals nearby Heroes +8 HP/s
      if (def.id === "paladin_keep") {
        const plot = BUILD_PLOTS.find((p) => p.id === t.plotId);
        if (plot) {
          for (const h of sim.heroes) {
            if (h.downedTimer <= 0 && Math.hypot(h.x - plot.x, h.y - plot.y) <= 120) {
              h.hp = Math.min(h.maxHp, h.hp + 8 * dt);
            }
          }
        }
      }
      continue;
    }

    const plot = BUILD_PLOTS.find((p) => p.id === t.plotId);
    if (!plot) continue;

    // Dragon Spire ★3 Dragon Sweep every 8s
    if (t.towerId === "dragon_spire" && t.star === 3) {
      t.dragonSweepTimer -= dt;
      if (t.dragonSweepTimer <= 0 && sim.enemies.length > 0) {
        t.dragonSweepTimer = 8.0;
        addFloat(sim, plot.x, plot.y - 34, "RỒNG LỬA QUÉT!", "#fb923c");
        for (const foe of sim.enemies) {
          if (foe.hp > 0 && Math.hypot(foe.x - plot.x, foe.y - plot.y) <= st.range + 40) {
            applyHitToEnemy(sim, foe, st.atk * 1.6, "MAGIC", t.gems, false, t.towerId);
          }
        }
      }
    }

    t.cooldown -= dt;
    if (t.cooldown > 0) continue;

    const inRange = sim.enemies
      .filter((e) => e.hp > 0 && (def.hitsFlying || !e.flying) && Math.hypot(e.x - plot.x, e.y - plot.y) <= st.range)
      .sort((a, b) => b.pathT - a.pathT);

    if (inRange.length === 0) continue;

    t.cooldown = 1 / st.aspd;
    t.attackCount += 1;
    t.recoil = 1;

    const critChance = 0.05 + (t.gems.includes("LIGHT") ? 0.2 : 0);
    const isCrit = Math.random() < critChance;

    // Frost Obelisk pulse AoE around tower
    if (t.towerId === "frost_obelisk") {
      sim.sfxEvents.push("attack_magic");
      for (const foe of inRange) {
        foe.slowTimer = Math.max(foe.slowTimer, 2.5);
        foe.slowRatio = Math.max(foe.slowRatio, 0.3);
        if (Math.random() < 0.2) foe.freezeTimer = Math.max(foe.freezeTimer, foe.isBoss ? 0.35 : 1.0);
        applyHitToEnemy(sim, foe, st.atk, "MAGIC", t.gems, isCrit);
      }
      continue;
    }

    // Storm Pylon Chain Lightning
    if (t.towerId === "storm_pylon") {
      sim.sfxEvents.push("attack_magic");
      const maxChain = st.chainCount ?? 4;
      const hitSet = new Set<string>();
      const pts: { x: number; y: number }[] = [{ x: plot.x, y: plot.y - 24 }];
      let curr = inRange[0];
      let bounce = 0;
      while (curr && bounce < maxChain) {
        hitSet.add(curr.uid);
        pts.push({ x: curr.x, y: curr.y - 8 });
        const mult = 1 + bounce * 0.15;
        applyHitToEnemy(sim, curr, st.atk * mult, "MAGIC", t.gems, isCrit);
        if (t.star === 3 && bounce === maxChain - 1 && !curr.isBoss) {
          curr.stunTimer = Math.max(curr.stunTimer, 0.8);
        }
        const next = sim.enemies.find(
          (e) => !hitSet.has(e.uid) && e.hp > 0 && Math.hypot(e.x - curr.x, e.y - curr.y) <= 110,
        );
        if (!next) break;
        curr = next;
        bounce++;
      }
      sim.chainArcs.push({ id: sim.nextFloatId++, points: pts, color: "#7dd3fc", life: 0.22 });
      continue;
    }

    // Standard projectile towers
    const targets = t.towerId === "archer" && t.star === 3 && t.attackCount % 4 === 0 ? inRange.slice(0, 2) : [inRange[0]];
    if (t.towerId === "tax_bastion" && t.star === 3 && t.attackCount % 10 === 0) {
      sim.goldEarned += 1;
      addFloat(sim, plot.x, plot.y - 26, "+1G", "#fde047");
    }

    const kind =
      t.towerId === "catapult"
        ? "stone"
        : t.towerId === "mage"
          ? "magic"
          : t.towerId === "dragon_spire"
            ? "fire"
            : t.towerId === "tax_bastion"
              ? "gold"
              : "arrow";

    sim.sfxEvents.push(kind === "stone" ? "attack_cannon" : kind === "magic" || kind === "fire" ? "attack_magic" : "attack_arrow");

    for (const target of targets) {
      sim.projectiles.push({
        uid: createUid("prj"),
        x: plot.x,
        y: plot.y - 20,
        tx: target.x,
        ty: target.y,
        targetUid: target.uid,
        progress: 0,
        speed: kind === "stone" ? 2.1 : 3.6,
        color:
          kind === "fire"
            ? "#f97316"
            : kind === "magic"
              ? "#38bdf8"
              : kind === "gold"
                ? "#fde047"
                : kind === "stone"
                  ? "#94a3b8"
                  : "#fef3c7",
        kind,
        damage: st.atk,
        damageType: def.damageType,
        aoeRadius: st.aoeRadius,
        stunDuration: t.towerId === "catapult" && t.star === 3 ? 0.4 : 0,
        shredMagicRes: t.towerId === "mage" && t.star === 3 ? 0.15 : 0,
        gems: [...t.gems],
        sourceTowerId: t.towerId,
        sourceStar: t.star,
        isCrit,
      });
    }
  }

  // 4. Heroes movement, respawn & combat
  for (const h of sim.heroes) {
    if (h.skillCooldown > 0) h.skillCooldown = Math.max(0, h.skillCooldown - dt);
    if (h.invulnTimer > 0) h.invulnTimer = Math.max(0, h.invulnTimer - dt);

    if (h.downedTimer > 0) {
      h.downedTimer = Math.max(0, h.downedTimer - dt);
      if (h.downedTimer === 0) {
        h.hp = h.maxHp;
        addFloat(sim, h.x, h.y - 20, "HỒI SINH!", "#4ade80");
      }
      continue;
    }

    const dx = h.rallyX - h.x;
    const dy = h.rallyY - h.y;
    const dist = Math.hypot(dx, dy);
    if (dist > 3) {
      const step = Math.min(dist, 95 * dt);
      h.x += (dx / dist) * step;
      h.y += (dy / dist) * step;
    }

    const def = HEROES[h.heroId];
    const mult = getStarMultiplier(h.star);
    h.attackCooldown -= dt;
    if (h.attackCooldown <= 0) {
      const target = sim.enemies
        .filter((e) => e.hp > 0 && (def.hitsFlying || !e.flying) && Math.hypot(e.x - h.x, e.y - h.y) <= def.range)
        .sort((a, b) => b.pathT - a.pathT)[0];

      if (target) {
        h.attackCooldown = 1 / def.aspd;
        const critChance = (h.heroId === "rogue" && h.star === 3 ? 0.25 : 0.05) + (h.gems.includes("LIGHT") ? 0.2 : 0);
        const isCrit = Math.random() < critChance;
        const extraGems = [...h.gems];
        if (h.heroId === "sol" && h.star === 3) {
          extraGems.push(Math.random() < 0.5 ? "FIRE" : "ICE");
        }
        applyHitToEnemy(sim, target, def.atk * mult, def.damageType, extraGems, isCrit);
        if (h.heroId === "rogue" && h.star === 3 && isCrit) {
          sim.goldEarned += 1;
          addFloat(sim, h.x, h.y - 22, "+1G", "#fde047");
        }
      }
    }
  }

  // 5. Soldiers respawn & melee attack
  for (const s of sim.soldiers) {
    if (s.respawnTimer > 0) {
      s.respawnTimer = Math.max(0, s.respawnTimer - dt);
      if (s.respawnTimer === 0) s.hp = s.maxHp;
      continue;
    }
    s.attackCooldown -= dt;
    if (s.attackCooldown <= 0) {
      const foe = sim.enemies.find((e) => e.hp > 0 && !e.flying && Math.hypot(e.x - s.x, e.y - s.y) <= 28);
      if (foe) {
        s.attackCooldown = 1.0;
        applyHitToEnemy(sim, foe, s.atk, "PHYS", [], false);
      }
    }
  }

  // 6. Projectiles step
  for (let i = sim.projectiles.length - 1; i >= 0; i--) {
    const p = sim.projectiles[i];
    const target = sim.enemies.find((e) => e.uid === p.targetUid && e.hp > 0);
    if (target) {
      p.tx = target.x;
      p.ty = target.y;
    }
    p.progress += p.speed * dt;
    if (p.progress >= 1) {
      if (p.aoeRadius) {
        for (const foe of sim.enemies) {
          if (foe.hp > 0 && Math.hypot(foe.x - p.tx, foe.y - p.ty) <= p.aoeRadius) {
            applyHitToEnemy(sim, foe, p.damage, p.damageType, p.gems, p.isCrit, p.sourceTowerId);
            if (p.stunDuration && !foe.isBoss) foe.stunTimer = Math.max(foe.stunTimer, p.stunDuration);
          }
        }
      } else if (target) {
        if (p.shredMagicRes) target.magicResShred = Math.min(0.6, target.magicResShred + p.shredMagicRes);
        applyHitToEnemy(sim, target, p.damage, p.damageType, p.gems, p.isCrit, p.sourceTowerId);
        // Lightning Gem chain every 3rd hit
        if (p.gems.includes("LIGHTNING") && Math.random() < 0.34) {
          const near = sim.enemies
            .filter((e) => e.uid !== target.uid && e.hp > 0 && Math.hypot(e.x - target.x, e.y - target.y) <= 95)
            .slice(0, 3);
          for (const n of near) {
            applyHitToEnemy(sim, n, p.damage * 0.6, "MAGIC", p.gems.includes("POISON") ? ["LIGHTNING", "POISON"] : [], false);
          }
        }
      }
      sim.projectiles.splice(i, 1);
    }
  }

  // 7. Enemies movement, status DoTs, Boss mechanics, & blocking
  for (let i = sim.enemies.length - 1; i >= 0; i--) {
    const foe = sim.enemies[i];
    if (foe.hp <= 0) {
      sim.enemies.splice(i, 1);
      continue;
    }

    if (foe.reactionCooldown > 0) foe.reactionCooldown = Math.max(0, foe.reactionCooldown - dt);
    if (foe.bountyGoldTimer > 0) foe.bountyGoldTimer = Math.max(0, foe.bountyGoldTimer - dt);
    if (foe.lightAntiHealTimer > 0) foe.lightAntiHealTimer = Math.max(0, foe.lightAntiHealTimer - dt);
    if (foe.blindTimer > 0) foe.blindTimer = Math.max(0, foe.blindTimer - dt);
    if (foe.stunTimer > 0) foe.stunTimer = Math.max(0, foe.stunTimer - dt);
    if (foe.freezeTimer > 0) foe.freezeTimer = Math.max(0, foe.freezeTimer - dt);
    if (foe.slowTimer > 0) {
      foe.slowTimer = Math.max(0, foe.slowTimer - dt);
      if (foe.slowTimer === 0) foe.slowRatio = 0;
    }

    if (foe.burnTimer > 0) {
      foe.burnTimer = Math.max(0, foe.burnTimer - dt);
      foe.hp -= foe.burnDps * dt;
    }
    if (foe.poisonTimer > 0) {
      foe.poisonTimer = Math.max(0, foe.poisonTimer - dt);
      const trueDps = Math.min(40, foe.maxHp * 0.02);
      foe.hp -= trueDps * dt;
      if (foe.poisonTimer === 0) foe.poisonArmorShred = 0;
    }
    if (foe.hp <= 0) {
      awardEnemyKill(sim, foe, []);
      sim.enemies.splice(i, 1);
      continue;
    }

    // Dark Mage heal aura
    if (ENEMIES[foe.enemyId].healerAura) {
      foe.healAuraTimer -= dt;
      if (foe.healAuraTimer <= 0) {
        foe.healAuraTimer = 1.0;
        for (const ally of sim.enemies) {
          if (ally.hp > 0 && Math.hypot(ally.x - foe.x, ally.y - foe.y) <= 85) {
            const antiHeal = ally.lightAntiHealTimer > 0 ? 0.4 : 1.0;
            ally.hp = Math.min(ally.maxHp, ally.hp + 12 * antiHeal);
          }
        }
      }
    }

    // Boss special abilities
    if (foe.isBoss) {
      foe.bossAbilityTimer -= dt;
      if (foe.bossAbilityTimer <= 0) {
        if (foe.enemyId === "boss_orc") {
          foe.bossAbilityTimer = 10.0;
          addFloat(sim, foe.x, foe.y - 26, "GẦM TỐC ĐỘ!", "#f87171");
          for (const ally of sim.enemies) {
            if (Math.hypot(ally.x - foe.x, ally.y - foe.y) <= 130) {
              ally.speed = Math.round(ENEMIES[ally.enemyId].speed * 1.3);
            }
          }
        } else if (foe.enemyId === "boss_dragon" && sim.towers.length > 0) {
          foe.bossAbilityTimer = 9.0;
          const victim = sim.towers[Math.floor(Math.random() * sim.towers.length)];
          victim.frozenTimer = 4.0;
          const p = BUILD_PLOTS.find((bp) => bp.id === victim.plotId);
          if (p) addFloat(sim, p.x, p.y - 30, "KHÓA TRỤ 4s!", "#f97316");
        }
      }
    }

    // Melee engagement vs Heroes & Soldiers (ground units only)
    let blocked = false;
    if (!foe.flying && foe.freezeTimer <= 0 && foe.stunTimer <= 0) {
      const blockerHero = sim.heroes.find(
        (h) => h.downedTimer <= 0 && Math.hypot(h.x - foe.x, h.y - foe.y) <= 26,
      );
      const blockerSoldier = !blockerHero
        ? sim.soldiers.find((s) => s.respawnTimer <= 0 && Math.hypot(s.x - foe.x, s.y - foe.y) <= 22)
        : undefined;

      if (blockerHero) {
        blocked = true;
        foe.attackCooldown -= dt;
        if (foe.attackCooldown <= 0) {
          foe.attackCooldown = 1.1;
          if (blockerHero.invulnTimer <= 0) {
            const blindMult = foe.blindTimer > 0 ? 0.7 : 1.0;
            const rawFoeAtk = (foe.isBoss ? 26 : 12) * blindMult;
            const armor = HEROES[blockerHero.heroId].armor;
            const dmg = Math.max(2, Math.round(rawFoeAtk * (100 / (100 + armor))));
            blockerHero.hp -= dmg;
            if (blockerHero.hp <= 0) {
              blockerHero.hp = 0;
              blockerHero.downedTimer = blockerHero.star === 3 ? 9 : 12;
              addFloat(sim, blockerHero.x, blockerHero.y - 24, "NGẤT!", "#f87171");
            }
          } else if (blockerHero.heroId === "vanguard" && blockerHero.star === 3) {
            foe.hp -= 12;
          }
        }
      } else if (blockerSoldier) {
        blocked = true;
        foe.attackCooldown -= dt;
        if (foe.attackCooldown <= 0) {
          foe.attackCooldown = 1.1;
          const rawFoeAtk = foe.isBoss ? 24 : 11;
          const dmg = Math.max(2, Math.round(rawFoeAtk * (100 / (100 + blockerSoldier.armor))));
          blockerSoldier.hp -= dmg;
          if (blockerSoldier.reflectRatio > 0) foe.hp -= Math.round(dmg * blockerSoldier.reflectRatio);
          if (blockerSoldier.hp <= 0) {
            blockerSoldier.hp = 0;
            blockerSoldier.respawnTimer = 10.0;
          }
        }
      }
    }

    if (!blocked && foe.freezeTimer <= 0 && foe.stunTimer <= 0) {
      const effSpeed = foe.speed * (1 - foe.slowRatio);
      foe.pathT += (effSpeed * dt) / TOTAL_PATH_LEN;
      const pos = samplePath(foe.pathT);
      foe.x = pos.x;
      foe.y = pos.y;
    }

    if (foe.pathT >= 0.995) {
      sim.cityHp = Math.max(0, sim.cityHp - foe.cityDamage);
      addFloat(sim, foe.x - 14, foe.y - 16, `-${foe.cityDamage} HP`, "#ef4444");
      sim.enemies.splice(i, 1);
    }
  }

  // 8. VFX lifetimes
  for (let i = sim.chainArcs.length - 1; i >= 0; i--) {
    sim.chainArcs[i].life -= dt;
    if (sim.chainArcs[i].life <= 0) sim.chainArcs.splice(i, 1);
  }
  for (let i = sim.floatingTexts.length - 1; i >= 0; i--) {
    sim.floatingTexts[i].life -= dt;
    sim.floatingTexts[i].y -= 20 * dt;
    if (sim.floatingTexts[i].life <= 0) sim.floatingTexts.splice(i, 1);
  }
}
