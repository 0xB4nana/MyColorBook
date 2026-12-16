export type FactionId = "fantasy_aethel" | "steampunk_gear" | "scifi_neo";

export type ResourceKey = "wood" | "stone" | "mana";

export type DamageType = "PHYS" | "MAGIC" | "TRUE";

export type GemElement = "FIRE" | "ICE" | "LIGHTNING" | "POISON" | "LIGHT";

export type SymbolId =
  | "sym_forest"
  | "sym_sapling"
  | "sym_ancient_forest"
  | "sym_quarry"
  | "sym_mine"
  | "sym_mana"
  | "sym_coin"
  | "sym_lumberjack"
  | "sym_blacksmith"
  | "sym_peasant"
  | "sym_arcanist"
  | "sym_merchant"
  | "sym_treasury"
  | "sym_workshop"
  | "sym_key"
  | "sym_chest"
  | "sym_tax_collector"
  | "sym_bp_dragon"
  | "sym_bp_frost"
  | "sym_bp_tax"
  | "sym_hero_scroll";

export type ItemId =
  | "item_gear"
  | "item_seal"
  | "item_magnet"
  | "item_ledger"
  | "item_blueprint"
  | "item_horn"
  | "item_insurance"
  | "item_conveyor"
  | "item_furnace"
  | "item_hourglass"
  | "item_guild"
  | "item_dice";

export type TowerId =
  | "archer"
  | "catapult"
  | "mage"
  | "barracks"
  | "dragon_spire"
  | "frost_obelisk"
  | "storm_pylon"
  | "tax_bastion"
  | "paladin_keep";

export type HeroId = "vanguard" | "lyra" | "sol" | "rogue";

export type EnemyId =
  | "goblin"
  | "rebel"
  | "bat_rider"
  | "iron_knight"
  | "dark_mage"
  | "battering_ram"
  | "boss_orc"
  | "boss_dragon";

export type StarLevel = 1 | 2 | 3;

export type Rarity = "C" | "U" | "R";

export interface SymbolDef {
  id: SymbolId;
  name: string;
  rarity: Rarity;
  assetKey: string;
  baseGold: number;
  baseWood: number;
  baseStone: number;
  baseMana: number;
  shortLabel: string;
  synergyDesc: string;
  initialCountdown?: number;
  transformsInto?: SymbolId;
  isHatchable?: boolean;
  notDraftable?: boolean;
  dropsTowerId?: TowerId;
  dropsRandomHero?: boolean;
}

export interface ItemDef {
  id: ItemId;
  name: string;
  cost: number;
  icon: string;
  desc: string;
}

export interface TowerStarStats {
  atk: number;
  aspd: number;
  range: number;
  aoeRadius?: number;
  chainCount?: number;
  soldierCount?: number;
  soldierHp?: number;
  soldierAtk?: number;
  soldierArmor?: number;
  upgradeCost?: Partial<Record<ResourceKey, number>>;
}

export interface TowerDef {
  id: TowerId;
  name: string;
  category: "BASIC" | "ADVANCED";
  damageType: DamageType;
  hitsFlying: boolean;
  assetKey: string;
  buildCost?: Partial<Record<ResourceKey, number>>;
  sellValues: [number, number, number];
  stars: [TowerStarStats, TowerStarStats, TowerStarStats];
  specialDesc: string;
  star3Passive: string;
}

export interface HeroDef {
  id: HeroId;
  name: string;
  role: string;
  shopCost: number;
  assetKey: string;
  damageType: DamageType;
  hp: number;
  atk: number;
  aspd: number;
  armor: number;
  blockCount: number;
  range: number;
  hitsFlying: boolean;
  skillName: string;
  skillCooldown: number;
  skillDesc: string;
  star3Passive: string;
  sellValues: [number, number, number];
}

export interface EnemyDef {
  id: EnemyId;
  name: string;
  assetKey: string;
  baseHp: number;
  speed: number;
  armor: number;
  magicRes: number;
  flying: boolean;
  cityDamage: number;
  goldDrop: number;
  isBoss?: boolean;
  healerAura?: boolean;
}

export interface ElementDef {
  id: GemElement;
  name: string;
  color: string;
  shopCost: number;
  assetKey: string;
  shortDesc: string;
}

export interface ReactionDef {
  pair: [GemElement, GemElement];
  id: string;
  name: string;
  color: string;
  desc: string;
}

export interface StageWaveEntry {
  enemyId: EnemyId;
  count: number;
  interval: number;
  delay?: number;
}

export interface StageDef {
  stage: number;
  title: string;
  spinQuota: number;
  spinCost: number;
  taxDue: number;
  hpMult: number;
  entries: StageWaveEntry[];
  bossLabel?: string;
}

export interface FactionPack {
  id: FactionId;
  name: string;
  subtitle: string;
  playable: boolean;
  paletteBadge: string;
  resources: Record<ResourceKey, { label: string; icon: string }>;
  passiveName: string;
  passiveDesc: string;
  starterGold: number;
  starterCityHp: number;
  starterDeck: SymbolId[];
  starterHero: HeroId;
}

export interface DeckEntry {
  uid: string;
  symbolId: SymbolId;
  permanentBonus: number;
  countdown: number;
}

export type BenchCard =
  | {
      uid: string;
      kind: "TOWER";
      towerId: TowerId;
      star: StarLevel;
      gems: GemElement[];
    }
  | {
      uid: string;
      kind: "HERO";
      heroId: HeroId;
      star: StarLevel;
      gems: GemElement[];
    };

export interface SynergyLink {
  from: [number, number];
  to: [number, number];
  label: string;
}

export interface SpinEvent {
  kind: "destroy" | "transform" | "hatch" | "spawn" | "synergy";
  message: string;
  cellIndex?: number;
}

export interface SlotCell {
  index: number;
  deckUid: string | null;
  symbolId: SymbolId | null;
  gold: number;
  wood: number;
  stone: number;
  mana: number;
  permanentBonus: number;
  countdown: number;
  multipliedCorner: boolean;
  locked: boolean;
  destroyed?: boolean;
  transformed?: boolean;
  badge?: string;
  breakdown?: string[];
}

export interface SpinResult {
  grid: SlotCell[];
  gold: number;
  wood: number;
  stone: number;
  mana: number;
  links: SynergyLink[];
  events: SpinEvent[];
  benchDrops: BenchCard[];
  effectiveCost: number;
  ledgerDoubled: boolean;
  refundGold: number;
  summary: string;
  itemImpacts?: { itemId: ItemId; label: string }[];
}

export interface PlacedTower {
  uid: string;
  plotId: number;
  towerId: TowerId;
  star: StarLevel;
  gems: GemElement[];
  cooldown: number;
  attackCount: number;
  recoil: number;
  dragonSweepTimer: number;
  frozenTimer: number;
}

export interface PlacedHero {
  uid: string;
  heroId: HeroId;
  star: StarLevel;
  gems: GemElement[];
  x: number;
  y: number;
  rallyX: number;
  rallyY: number;
  hp: number;
  maxHp: number;
  downedTimer: number;
  attackCooldown: number;
  skillCooldown: number;
  invulnTimer: number;
}

export interface ActiveSoldier {
  uid: string;
  towerUid: string;
  x: number;
  y: number;
  homeX: number;
  homeY: number;
  hp: number;
  maxHp: number;
  atk: number;
  armor: number;
  respawnTimer: number;
  attackCooldown: number;
  reflectRatio: number;
}

export interface ActiveEnemy {
  uid: string;
  enemyId: EnemyId;
  pathT: number;
  x: number;
  y: number;
  hp: number;
  maxHp: number;
  speed: number;
  armor: number;
  magicRes: number;
  flying: boolean;
  cityDamage: number;
  goldDrop: number;
  isBoss: boolean;
  engagedByUid: string | null;
  attackCooldown: number;
  burnTimer: number;
  burnDps: number;
  slowTimer: number;
  slowRatio: number;
  freezeTimer: number;
  frostStacks: number;
  poisonTimer: number;
  poisonArmorShred: number;
  lightAntiHealTimer: number;
  blindTimer: number;
  stunTimer: number;
  magicResShred: number;
  reactionCooldown: number;
  bountyGoldTimer: number;
  bountyGoldAmount: number;
  bossAbilityTimer: number;
  healAuraTimer: number;
}

export interface Projectile {
  uid: string;
  x: number;
  y: number;
  tx: number;
  ty: number;
  targetUid: string;
  progress: number;
  speed: number;
  color: string;
  kind: "arrow" | "stone" | "magic" | "fire" | "ice" | "bolt" | "gold";
  damage: number;
  damageType: DamageType;
  aoeRadius?: number;
  stunDuration?: number;
  shredMagicRes?: number;
  gems: GemElement[];
  sourceTowerId?: TowerId;
  sourceStar?: StarLevel;
  isCrit: boolean;
}

export interface FloatingText {
  id: number;
  x: number;
  y: number;
  text: string;
  color: string;
  life: number;
}

export interface FireZone {
  id: number;
  x: number;
  y: number;
  radius: number;
  dps: number;
  timer: number;
}

export interface ChainArc {
  id: number;
  points: { x: number; y: number }[];
  color: string;
  life: number;
}

export type GamePhase = "START" | "PREP" | "WAVE" | "TAX" | "DRAFT" | "SHOP" | "VICTORY" | "GAME_OVER";

export interface DraftState {
  items: ItemId[];
  pickedItem: ItemId | null;
}

export interface ShopState {
  heroes: HeroId[];
  gems: GemElement[];
  items: ItemId[];
  rerollCount: number;
}
