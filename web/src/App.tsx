import React, { useCallback, useEffect, useRef, useState } from "react";
import { sfx } from "./audio/sfx";
import { BattlefieldCanvas } from "./components/BattlefieldCanvas";
import { BottomDock, BottomTabId } from "./components/BottomDock";
import { LeftPanel, LeftTabId } from "./components/LeftPanel";
import { EndModal, StartScreen } from "./components/StartAndEndModals";
import { TopHud } from "./components/TopHud";
import { FACTIONS, HEROES, TOWERS } from "./data/factions/fantasy_aethel";
import { ITEMS } from "./data/shared/items";
import { STAGES } from "./data/shared/stages";
import {
  BenchCard,
  DeckEntry,
  DraftState,
  FactionId,
  GamePhase,
  GemElement,
  HeroId,
  ItemId,
  PlacedHero,
  PlacedTower,
  ShopState,
  SlotCell,
  SpinResult,
  StarLevel,
  SymbolId,
  TowerId,
} from "./data/types";
import {
  applyTaxPayment,
  generateDraft,
  generateShop,
  getBenchCardSellValue,
  getHeroSellValue,
  getShopRerollCost,
  getTowerSellValue,
  REMOVAL_TOKEN_COST,
  REROLL_TOKEN_COST,
} from "./engine/economyEngine";
import {
  createDeckEntry,
  createEmptyGrid,
  createUid,
  generatePostSpinChoices,
  getMaxSpinsForStage,
  GRID_SIZE,
  resolveSpin,
} from "./engine/slotEngine";
import {
  buildSpawnQueue,
  createInitialSimulation,
  getStarMultiplier,
  stepTD,
  syncBarracksSoldiers,
  TDSimulation,
  triggerHeroSkill,
} from "./engine/tdEngine";

const MAX_BENCH = 8;
const MAX_DEPLOYED_HEROES = 3;

function buildStarterDeck(symbols: SymbolId[]): DeckEntry[] {
  return symbols.map((sid) => createDeckEntry(sid));
}

export const App: React.FC = () => {
  const [factionId, setFactionId] = useState<FactionId>("fantasy_aethel");
  const [phase, setPhase] = useState<GamePhase>("START");
  const [endReason, setEndReason] = useState<string>("");

  const [stageIdx, setStageIdx] = useState(0);
  const [gold, setGold] = useState(40);
  const [wood, setWood] = useState(4);
  const [stone, setStone] = useState(2);
  const [mana, setMana] = useState(0);
  const [debt, setDebt] = useState(0);
  const [debtStrikes, setDebtStrikes] = useState(0);
  const [spinsInStage, setSpinsInStage] = useState(0);
  const [totalSpinsRun, setTotalSpinsRun] = useState(0);
  const [rerollTokens, setRerollTokens] = useState(1);
  const [removalTokens, setRemovalTokens] = useState(1);
  const [spinAnimSeq, setSpinAnimSeq] = useState(0);
  const [pendingSymbolChoices, setPendingSymbolChoices] = useState<SymbolId[] | null>(null);

  const [deck, setDeck] = useState<DeckEntry[]>([]);
  const [items, setItems] = useState<ItemId[]>([]);
  const [grid, setGrid] = useState<SlotCell[]>(() => createEmptyGrid());
  const [lastSpin, setLastSpin] = useState<SpinResult | null>(null);
  const [lockedIndices, setLockedIndices] = useState<number[]>([]);

  const [bench, setBench] = useState<BenchCard[]>([]);
  const [gemBag, setGemBag] = useState<GemElement[]>([]);

  const [drawerOpen, setDrawerOpen] = useState(true);
  const [leftTab, setLeftTab] = useState<LeftTabId>("slot");
  const [bottomTab, setBottomTab] = useState<BottomTabId>("bench");
  const [paused, setPaused] = useState(false);
  const [fastForward, setFastForward] = useState(false);
  const [muted, setMuted] = useState(false);

  const [selectedBenchUid, setSelectedBenchUid] = useState<string | null>(null);
  const [selectedBuildTower, setSelectedBuildTower] = useState<TowerId | null>(null);
  const [selectedGemIndex, setSelectedGemIndex] = useState<number | null>(null);
  const [selectedHeroUid, setSelectedHeroUid] = useState<string | null>(null);

  const [draft, setDraft] = useState<DraftState | null>(null);
  const [shop, setShop] = useState<ShopState | null>(null);
  const [waveClearedWaitingQuota, setWaveClearedWaitingQuota] = useState(false);

  const simRef = useRef<TDSimulation>(createInitialSimulation("vanguard"));
  const [tickVersion, setTickVersion] = useState(0);

  const faction = FACTIONS[factionId];
  const stage = STAGES[Math.min(stageIdx, STAGES.length - 1)];
  const maxSpins = getMaxSpinsForStage(stage.spinQuota, items);
  const spinsLeft = Math.max(0, maxSpins - spinsInStage);

  const clearSelections = () => {
    setSelectedBenchUid(null);
    setSelectedBuildTower(null);
    setSelectedGemIndex(null);
    setSelectedHeroUid(null);
  };

  const startRun = (fid: FactionId) => {
    const f = FACTIONS[fid];
    setFactionId(fid);
    setStageIdx(0);
    setGold(f.starterGold);
    setWood(4);
    setStone(2);
    setMana(0);
    setDebt(0);
    setDebtStrikes(0);
    setSpinsInStage(0);
    setTotalSpinsRun(0);
    setRerollTokens(1);
    setRemovalTokens(1);
    setSpinAnimSeq(0);
    setPendingSymbolChoices(null);
    setDeck(buildStarterDeck(f.starterDeck));
    setItems([]);
    setLockedIndices([]);
    setBench([]);
    setGemBag([]);
    setDraft(null);
    setShop(null);
    setWaveClearedWaitingQuota(false);
    simRef.current = createInitialSimulation(f.starterHero);
    clearSelections();

    setGrid(createEmptyGrid());
    setLastSpin(null);
    setDrawerOpen(true);
    setLeftTab("slot");
    setBottomTab("bench");
    setPhase("PREP");
  };

  // Fixed-timestep simulation loop during WAVE
  useEffect(() => {
    if (phase !== "WAVE") return;
    let rafId = 0;
    let prev = performance.now();
    let uiTimer = 0;

    const frame = (now: number) => {
      const rawDt = Math.min(0.05, (now - prev) / 1000);
      prev = now;
      const slowMo = drawerOpen && leftTab === "slot";
      const timeScale = paused ? 0 : slowMo ? 0.25 : fastForward ? 2.0 : 1.0;

      const sim = simRef.current;
      stepTD(sim, rawDt, timeScale);

      if (sim.goldEarned > 0) {
        const gained = sim.goldEarned;
        sim.goldEarned = 0;
        setGold((g) => g + gained);
      }
      if (sim.sfxEvents.length > 0) {
        const s = sim.sfxEvents.shift()!;
        sim.sfxEvents.length = 0;
        sfx.play(s);
      }

      if (sim.cityHp <= 0) {
        setEndReason("Thành trì đã thất thủ trước đợt tấn công của quái vật!");
        setPhase("GAME_OVER");
        return;
      }

      const waveDone = sim.spawnQueue.length === 0 && sim.enemies.length === 0;
      if (waveDone) {
        for (const h of sim.heroes) {
          h.downedTimer = 0;
          h.hp = h.maxHp;
        }
        sim.projectiles = [];
        sim.fireZones = [];
        sim.chainArcs = [];

        if (stage.stage === 6) {
          setEndReason("Bạn đã đánh bại Rồng Công Thành và giữ vững Vương Quốc Aethel qua 6 kỳ Thuế!");
          setPhase("VICTORY");
          return;
        }

        if (spinsInStage >= maxSpins) {
          setPendingSymbolChoices(null);
          setWaveClearedWaitingQuota(false);
          setPhase("TAX");
          setDrawerOpen(true);
          setLeftTab("tax");
        } else {
          setWaveClearedWaitingQuota(true);
          setPhase("PREP");
          setDrawerOpen(true);
          setLeftTab("slot");
        }
        setTickVersion((v) => v + 1);
        return;
      }

      uiTimer += rawDt;
      if (uiTimer >= 0.1) {
        uiTimer = 0;
        setTickVersion((v) => v + 1);
      }
      rafId = requestAnimationFrame(frame);
    };

    rafId = requestAnimationFrame(frame);
    return () => cancelAnimationFrame(rafId);
  }, [phase, drawerOpen, leftTab, paused, fastForward, spinsInStage, maxSpins, stage]);

  const handleSpin = useCallback(() => {
    if (spinsInStage >= maxSpins || pendingSymbolChoices !== null) return;

    const { result, nextDeck } = resolveSpin({
      deck,
      items,
      lockedIndices,
      prevGrid: grid,
      baseSpinCost: stage.spinCost,
      currentGold: gold,
      spinsCompletedInStage: spinsInStage,
      maxSpinsInStage: maxSpins,
      totalSpinsRun,
      placedTowerCount: simRef.current.towers.length,
      benchCount: bench.length,
      maxBench: MAX_BENCH,
    });

    if (gold < result.effectiveCost) return;

    sfx.resetCombo();
    sfx.play("lever_pull");
    sfx.play("reel_stop");
    if (result.links.length > 0 || result.events.length > 0) sfx.play("synergy_ding");
    if (result.benchDrops.length > 0) sfx.play("card_drop");

    setGold((g) => g - result.effectiveCost + result.gold);
    setWood((w) => w + result.wood);
    setStone((s) => s + result.stone);
    setMana((m) => m + result.mana);
    setDeck(nextDeck);
    setGrid(result.grid);
    setLastSpin(result);
    setSpinAnimSeq((n) => n + 1);

    if (result.benchDrops.length > 0) {
      setBench((prev) => [...prev, ...result.benchDrops].slice(0, MAX_BENCH));
    }

    const nextSpins = spinsInStage + 1;
    setSpinsInStage(nextSpins);
    setTotalSpinsRun((n) => n + 1);

    // LbaL: offer 3 symbols after every spin EXCEPT the final spin of the stage
    if (nextSpins < maxSpins) {
      setPendingSymbolChoices(generatePostSpinChoices(stage.stage));
    } else if (waveClearedWaitingQuota) {
      setPendingSymbolChoices(null);
      setWaveClearedWaitingQuota(false);
      setPhase("TAX");
      setDrawerOpen(true);
      setLeftTab("tax");
    }
  }, [
    spinsInStage,
    maxSpins,
    pendingSymbolChoices,
    deck,
    items,
    lockedIndices,
    grid,
    stage,
    gold,
    totalSpinsRun,
    bench.length,
    waveClearedWaitingQuota,
  ]);

  const handlePickPostSpinSymbol = (sid: SymbolId) => {
    if (!pendingSymbolChoices) return;
    setDeck((prev) => (prev.length >= GRID_SIZE ? prev : [...prev, createDeckEntry(sid)]));
    setPendingSymbolChoices(null);
    sfx.play("card_drop");
  };

  const handleRerollPostSpinChoices = () => {
    if (!pendingSymbolChoices || rerollTokens <= 0) return;
    setRerollTokens((n) => n - 1);
    setPendingSymbolChoices(generatePostSpinChoices(stage.stage));
    sfx.play("reel_stop");
  };

  const handleSkipPostSpinChoices = () => {
    setPendingSymbolChoices(null);
  };

  const handleSkipRemainingSpinsToTax = () => {
    if (!waveClearedWaitingQuota || pendingSymbolChoices !== null) return;
    setWaveClearedWaitingQuota(false);
    setPhase("TAX");
    setDrawerOpen(true);
    setLeftTab("tax");
  };

  const handleToggleLockCell = (index: number) => {
    if (!items.includes("item_dice")) return;
    setLockedIndices((prev) => {
      if (prev.includes(index)) return prev.filter((i) => i !== index);
      if (prev.length >= 2) return [prev[1], index];
      return [...prev, index];
    });
  };

  const handleStartWave = () => {
    if (phase !== "PREP" || waveClearedWaitingQuota) return;
    const sim = simRef.current;
    sim.spawnQueue = buildSpawnQueue(stage);
    sim.waveElapsed = 0;
    sim.hpMult = stage.hpMult;
    clearSelections();
    setPhase("WAVE");
  };

  const handleBuildBasicTower = (plotId: number, towerId: TowerId) => {
    const def = TOWERS[towerId];
    const cost = def.buildCost ?? {};
    const cw = cost.wood ?? 0;
    const cs = cost.stone ?? 0;
    const cm = cost.mana ?? 0;
    if (wood < cw || stone < cs || mana < cm) return;

    setWood((w) => w - cw);
    setStone((s) => s - cs);
    setMana((m) => m - cm);

    const newTower: PlacedTower = {
      uid: createUid("twr"),
      plotId,
      towerId,
      star: 1,
      gems: [],
      cooldown: 0,
      attackCount: 0,
      recoil: 0,
      dragonSweepTimer: 4,
      frozenTimer: 0,
    };
    simRef.current.towers.push(newTower);
    syncBarracksSoldiers(simRef.current);
    sfx.play("tower_build");
    setSelectedBuildTower(null);
    setTickVersion((v) => v + 1);
  };

  const handlePlaceBenchCard = (plotId: number, benchUid: string) => {
    const card = bench.find((b) => b.uid === benchUid);
    if (!card || card.kind !== "TOWER") return;

    const newTower: PlacedTower = {
      uid: createUid("twr"),
      plotId,
      towerId: card.towerId,
      star: card.star,
      gems: [...card.gems],
      cooldown: 0,
      attackCount: 0,
      recoil: 0,
      dragonSweepTimer: 4,
      frozenTimer: 0,
    };
    simRef.current.towers.push(newTower);
    syncBarracksSoldiers(simRef.current);
    setBench((prev) => prev.filter((b) => b.uid !== benchUid));
    setSelectedBenchUid(null);
    sfx.play("tower_build");
    setTickVersion((v) => v + 1);
  };

  const handleDeployBenchHero = (card: BenchCard) => {
    if (card.kind !== "HERO" || simRef.current.heroes.length >= MAX_DEPLOYED_HEROES) return;
    const def = HEROES[card.heroId];
    const mult = getStarMultiplier(card.star);
    const maxHp = Math.round(def.hp * mult);
    const placed: PlacedHero = {
      uid: createUid("hero"),
      heroId: card.heroId,
      star: card.star,
      gems: [...card.gems],
      x: 495,
      y: 222,
      rallyX: 495,
      rallyY: 222,
      hp: maxHp,
      maxHp,
      downedTimer: 0,
      attackCooldown: 0,
      skillCooldown: 0,
      invulnTimer: 0,
    };
    simRef.current.heroes.push(placed);
    setBench((prev) => prev.filter((b) => b.uid !== card.uid));
    setSelectedBenchUid(null);
    sfx.play("tower_build");
    setTickVersion((v) => v + 1);
  };

  const awardAethelMergeBonus = (nextStar: StarLevel) => {
    if (factionId !== "fantasy_aethel") return;
    setGold((g) => g + (nextStar === 2 ? 8 : 20));
  };

  const handleMergeBenchPair = (uidA: string, uidB: string) => {
    const a = bench.find((b) => b.uid === uidA);
    const b = bench.find((b) => b.uid === uidB);
    if (!a || !b || a.uid === b.uid || a.kind !== b.kind || a.star !== b.star || a.star >= 3) return;
    if (a.kind === "TOWER" && b.kind === "TOWER" && a.towerId !== b.towerId) return;
    if (a.kind === "HERO" && b.kind === "HERO" && a.heroId !== b.heroId) return;

    const nextStar = (a.star + 1) as StarLevel;
    const mergedGems = [...a.gems, ...b.gems].slice(0, 2);
    const upgraded: BenchCard = { ...a, star: nextStar, gems: mergedGems };
    setBench((prev) => [upgraded, ...prev.filter((c) => c.uid !== uidA && c.uid !== uidB)]);
    setSelectedBenchUid(null);
    awardAethelMergeBonus(nextStar);
    sfx.play("merge_burst");
  };

  const handleUpgradeBasicTower = (towerUid: string) => {
    const tower = simRef.current.towers.find((t) => t.uid === towerUid);
    if (!tower || tower.star >= 3) return;
    const def = TOWERS[tower.towerId];
    if (def.category !== "BASIC") return;
    const cost = def.stars[tower.star - 1].upgradeCost;
    if (!cost) return;
    const cw = cost.wood ?? 0;
    const cs = cost.stone ?? 0;
    const cm = cost.mana ?? 0;
    if (wood < cw || stone < cs || mana < cm) return;

    setWood((w) => w - cw);
    setStone((s) => s - cs);
    setMana((m) => m - cm);
    tower.star = (tower.star + 1) as StarLevel;
    syncBarracksSoldiers(simRef.current);
    sfx.play("merge_burst");
    setTickVersion((v) => v + 1);
  };

  const handleMergePlacedTowerWithBench = (towerUid: string, benchUid: string) => {
    const tower = simRef.current.towers.find((t) => t.uid === towerUid);
    const card = bench.find((b) => b.uid === benchUid);
    if (!tower || !card || card.kind !== "TOWER" || card.towerId !== tower.towerId || card.star !== tower.star || tower.star >= 3) {
      return;
    }
    const nextStar = (tower.star + 1) as StarLevel;
    tower.star = nextStar;
    tower.gems = [...tower.gems, ...card.gems].slice(0, 2);
    syncBarracksSoldiers(simRef.current);
    setBench((prev) => prev.filter((b) => b.uid !== benchUid));
    awardAethelMergeBonus(nextStar);
    sfx.play("merge_burst");
    setTickVersion((v) => v + 1);
  };

  const handleSocketGem = (towerUid: string, gemIndex: number) => {
    const gem = gemBag[gemIndex];
    const tower = simRef.current.towers.find((t) => t.uid === towerUid);
    if (!gem || !tower) return;
    const maxSlots = tower.star >= 2 ? 2 : 1;
    if (tower.gems.length >= maxSlots) return;

    tower.gems.push(gem);
    setGemBag((prev) => prev.filter((_, idx) => idx !== gemIndex));
    setSelectedGemIndex(null);
    sfx.play("gem_socket");
    setTickVersion((v) => v + 1);
  };

  const handleSellTower = (towerUid: string) => {
    const tower = simRef.current.towers.find((t) => t.uid === towerUid);
    if (!tower) return;
    setGold((g) => g + getTowerSellValue(tower));
    simRef.current.towers = simRef.current.towers.filter((t) => t.uid !== towerUid);
    syncBarracksSoldiers(simRef.current);
    sfx.play("coin_drop");
    setTickVersion((v) => v + 1);
  };

  const handleSellHero = (heroUid: string) => {
    if (simRef.current.heroes.length <= 1) return;
    const hero = simRef.current.heroes.find((h) => h.uid === heroUid);
    if (!hero) return;
    setGold((g) => g + getHeroSellValue(hero));
    simRef.current.heroes = simRef.current.heroes.filter((h) => h.uid !== heroUid);
    sfx.play("coin_drop");
    setTickVersion((v) => v + 1);
  };

  const handleSellBenchCard = (uid: string) => {
    const card = bench.find((c) => c.uid === uid);
    if (!card) return;
    setGold((g) => g + getBenchCardSellValue(card));
    setBench((prev) => prev.filter((c) => c.uid !== uid));
    sfx.play("coin_drop");
  };

  const openPostTaxFlow = () => {
    setRerollTokens((n) => n + 1);
    setRemovalTokens((n) => n + 1);
    const nextDraft = generateDraft(items);
    if (nextDraft.items.length === 0) {
      setDraft(null);
      setShop(generateShop(items));
      setPhase("SHOP");
      setLeftTab("shop");
    } else {
      setDraft(nextDraft);
      setPhase("DRAFT");
      setLeftTab("tax");
    }
  };

  const handlePayTax = () => {
    if (phase !== "TAX") return;
    const res = applyTaxPayment(gold, stage.taxDue, debt, debtStrikes, false);
    setGold(res.nextGold);
    setDebt(res.nextDebt);
    setDebtStrikes(res.nextDebtStrikes);
    sfx.play("tax_paid");
    openPostTaxFlow();
  };

  const handleDeferDebt = () => {
    if (phase !== "TAX") return;
    const res = applyTaxPayment(gold, stage.taxDue, debt, debtStrikes, true);
    setGold(res.nextGold);
    setDebt(res.nextDebt);
    setDebtStrikes(res.nextDebtStrikes);
    sfx.play("debt_warn");
    if (res.gameOver) {
      setEndReason("Bạn đã trễ nợ Thuế 3 kỳ liên tiếp và bị Hội Đồng Thành Phố truất ngôi!");
      setPhase("GAME_OVER");
      return;
    }
    openPostTaxFlow();
  };

  const handlePickDraftItem = (id: ItemId) => {
    if (!draft || draft.pickedItem) return;
    const updatedItems = items.includes(id) || items.length >= 8 ? items : [...items, id];
    setItems(updatedItems);
    setDraft(null);
    sfx.play("card_drop");
    setShop(generateShop(updatedItems));
    setPhase("SHOP");
    setLeftTab("shop");
  };

  const handleProceedNextStage = () => {
    const nextIdx = stageIdx + 1;
    if (nextIdx >= STAGES.length) return;
    setStageIdx(nextIdx);
    setSpinsInStage(0);
    setPendingSymbolChoices(null);
    setPhase("PREP");
    setLeftTab("slot");
  };

  const slowMoActive = phase === "WAVE" && drawerOpen && leftTab === "slot";

  const leftTabs: { id: LeftTabId; icon: string; short: string; alert?: boolean }[] = [
    { id: "slot", icon: "🎰", short: "4×5", alert: waveClearedWaitingQuota || pendingSymbolChoices !== null },
    { id: "tax", icon: "📜", short: "THUẾ", alert: phase === "TAX" || phase === "DRAFT" },
    { id: "shop", icon: "💰", short: "SHOP", alert: phase === "SHOP" },
    { id: "deck", icon: "📖", short: "DECK" },
  ];

  const selectedBenchCard = bench.find((b) => b.uid === selectedBenchUid);

  return (
    <div className="app-shell">
      <div className="game-viewport">
        <TopHud
          faction={faction}
          stage={stage}
          gold={gold}
          wood={wood}
          stone={stone}
          mana={mana}
          cityHp={simRef.current.cityHp}
          maxCityHp={simRef.current.maxCityHp}
          heroCount={simRef.current.heroes.length}
          maxHeroes={MAX_DEPLOYED_HEROES}
          spinsLeft={spinsLeft}
          maxSpins={maxSpins}
          rerollTokens={rerollTokens}
          removalTokens={removalTokens}
          debt={debt}
          debtStrikes={debtStrikes}
          fastForward={fastForward}
          muted={muted}
          onToggleFastForward={() => setFastForward((v) => !v)}
          onToggleMute={() => {
            sfx.muted = !muted;
            setMuted(!muted);
          }}
        />

        <div className="main-split">
          <aside className={`left-drawer ${drawerOpen ? "" : "collapsed"}`}>
            <LeftPanel
              faction={faction}
              leftTab={leftTab}
              phase={phase}
              stage={stage}
              gold={gold}
              debt={debt}
              debtStrikes={debtStrikes}
              spinsInStage={spinsInStage}
              maxSpins={maxSpins}
              rerollTokens={rerollTokens}
              removalTokens={removalTokens}
              spinAnimSeq={spinAnimSeq}
              pendingSymbolChoices={pendingSymbolChoices}
              deck={deck}
              items={items}
              grid={grid}
              lastSpin={lastSpin}
              lockedIndices={lockedIndices}
              draft={draft}
              shop={shop}
              towers={simRef.current.towers}
              heroes={simRef.current.heroes}
              bench={bench}
              waveClearedWaitingQuota={waveClearedWaitingQuota}
              onSpin={handleSpin}
              onPickPostSpinSymbol={handlePickPostSpinSymbol}
              onRerollPostSpinChoices={handleRerollPostSpinChoices}
              onSkipPostSpinChoices={handleSkipPostSpinChoices}
              onSkipRemainingSpinsToTax={handleSkipRemainingSpinsToTax}
              onToggleLockCell={handleToggleLockCell}
              onPayTax={handlePayTax}
              onDeferDebt={handleDeferDebt}
              onSellTower={handleSellTower}
              onSellHero={handleSellHero}
              onSellBenchCard={handleSellBenchCard}
              onPickDraftItem={handlePickDraftItem}
              onBuyHero={(hid: HeroId) => {
                const cost = HEROES[hid].shopCost;
                if (gold < cost || bench.length >= MAX_BENCH) return;
                setGold((g) => g - cost);
                setBench((prev) => [
                  ...prev,
                  { uid: createUid("hero_card"), kind: "HERO", heroId: hid, star: 1, gems: [] },
                ]);
                sfx.play("card_drop");
              }}
              onBuyGem={(el: GemElement) => {
                const cost = el === "LIGHT" ? 24 : el === "POISON" ? 22 : 20;
                if (gold < cost) return;
                setGold((g) => g - cost);
                setGemBag((prev) => [...prev, el]);
                sfx.play("gem_socket");
              }}
              onBuyItem={(iid: ItemId) => {
                const it = ITEMS[iid];
                if (gold < it.cost || items.includes(iid) || items.length >= 8) return;
                setGold((g) => g - it.cost);
                setItems((prev) => [...prev, iid]);
                sfx.play("card_drop");
              }}
              onBuyRerollToken={() => {
                if (gold < REROLL_TOKEN_COST) return;
                setGold((g) => g - REROLL_TOKEN_COST);
                setRerollTokens((n) => n + 1);
                sfx.play("card_drop");
              }}
              onBuyRemovalToken={() => {
                if (gold < REMOVAL_TOKEN_COST) return;
                setGold((g) => g - REMOVAL_TOKEN_COST);
                setRemovalTokens((n) => n + 1);
                sfx.play("card_drop");
              }}
              onRerollShop={() => {
                if (!shop) return;
                const cost = getShopRerollCost(shop.rerollCount);
                if (gold < cost) return;
                setGold((g) => g - cost);
                setShop(generateShop(items, shop.rerollCount + 1));
              }}
              onRemoveDeckEntryWithToken={(uid: string) => {
                if (removalTokens <= 0 || deck.length <= 4) return;
                setRemovalTokens((n) => n - 1);
                setDeck((prev) => prev.filter((d) => d.uid !== uid));
                sfx.play("lever_pull");
              }}
              onProceedNextStage={handleProceedNextStage}
            />
          </aside>

          <nav className="tab-rail">
            <button
              type="button"
              className="toggle-btn"
              onClick={() => setDrawerOpen((v) => !v)}
              title="Thu gọn / Mở rộng Bảng Điều Hành 35%"
            >
              <span>{drawerOpen ? "<<<" : ">>>"}</span>
              <span style={{ fontSize: 8 }}>{drawerOpen ? "THU" : "MỞ"}</span>
            </button>

            <div className="rail-tabs">
              {leftTabs.map((t) => (
                <button
                  key={t.id}
                  type="button"
                  className={`rail-tab-btn ${drawerOpen && leftTab === t.id ? "active" : ""}`}
                  onClick={() => {
                    setLeftTab(t.id);
                    if (!drawerOpen) setDrawerOpen(true);
                  }}
                >
                  {t.alert && <span className="rail-dot" />}
                  <span style={{ fontSize: 16 }}>{t.icon}</span>
                  <span className="tab-lbl">{t.short}</span>
                </button>
              ))}
            </div>

            <button
              type="button"
              className="pause-btn"
              onClick={() => setPaused((v) => !v)}
              title="Pause / Tiếp tục Chiến trường"
            >
              {paused ? "▶" : "⏸"}
            </button>
          </nav>

          <main className="right-stage">
            <BattlefieldCanvas
              simRef={simRef}
              phase={phase}
              slowMo={slowMoActive}
              paused={paused}
              fastForward={fastForward}
              wood={wood}
              stone={stone}
              mana={mana}
              bench={bench}
              gemBag={gemBag}
              selectedBenchUid={selectedBenchUid}
              selectedBuildTower={selectedBuildTower}
              selectedGemIndex={selectedGemIndex}
              selectedHeroUid={selectedHeroUid}
              onBuildBasicTower={handleBuildBasicTower}
              onPlaceBenchTower={handlePlaceBenchCard}
              onUpgradeBasicTower={handleUpgradeBasicTower}
              onMergePlacedTowerWithBench={handleMergePlacedTowerWithBench}
              onSocketGem={handleSocketGem}
              onSellTower={handleSellTower}
              onMoveHero={(uid, x, y) => {
                const h = simRef.current.heroes.find((hr) => hr.uid === uid);
                if (h) {
                  h.rallyX = x;
                  h.rallyY = y;
                  setSelectedHeroUid(null);
                }
              }}
              onTriggerSkill={(uid) => {
                if (triggerHeroSkill(simRef.current, uid)) {
                  setTickVersion((v) => v + 1);
                }
              }}
              tickVersion={tickVersion}
            />

            {selectedBenchCard?.kind === "HERO" && (
              <div style={{ padding: "5px 10px", background: "#1e3a5f", color: "#dbeafe", fontSize: 11, display: "flex", justifyContent: "space-between", alignItems: "center" }}>
                <span>
                  Đã chọn Hero <strong>{HEROES[selectedBenchCard.heroId].name}</strong> ★{selectedBenchCard.star} từ Bench
                </span>
                <button
                  type="button"
                  className="btn btn-green"
                  disabled={simRef.current.heroes.length >= MAX_DEPLOYED_HEROES}
                  onClick={() => handleDeployBenchHero(selectedBenchCard)}
                >
                  ⚔️ TRIỂN KHAI RA ĐƯỜNG ({simRef.current.heroes.length}/{MAX_DEPLOYED_HEROES})
                </button>
              </div>
            )}

            <BottomDock
              bottomTab={bottomTab}
              onChangeTab={setBottomTab}
              phase={phase}
              stage={stage}
              bench={bench}
              gemBag={gemBag}
              heroes={simRef.current.heroes}
              maxHeroes={MAX_DEPLOYED_HEROES}
              wood={wood}
              stone={stone}
              mana={mana}
              selectedBenchUid={selectedBenchUid}
              selectedBuildTower={selectedBuildTower}
              selectedGemIndex={selectedGemIndex}
              selectedHeroUid={selectedHeroUid}
              onSelectBenchCard={(uid) => {
                clearSelections();
                setSelectedBenchUid(uid);
              }}
              onMergeBenchPair={handleMergeBenchPair}
              onSelectBuildTower={(tid) => {
                clearSelections();
                setSelectedBuildTower(tid);
              }}
              onSelectGemIndex={(idx) => {
                clearSelections();
                setSelectedGemIndex(idx);
              }}
              onSelectHeroUid={(uid) => {
                clearSelections();
                setSelectedHeroUid(uid);
              }}
              onStartWave={handleStartWave}
            />
          </main>
        </div>
      </div>

      {phase === "START" && <StartScreen onStartRun={startRun} />}
      {(phase === "VICTORY" || phase === "GAME_OVER") && (
        <EndModal
          outcome={phase}
          reason={endReason}
          stage={stage.stage}
          gold={gold}
          onRestart={() => setPhase("START")}
        />
      )}
    </div>
  );
};
