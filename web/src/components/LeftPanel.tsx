import React, { useEffect, useState } from "react";
import { HEROES, SYMBOLS, TOWERS } from "../data/factions/fantasy_aethel";
import { ELEMENTS } from "../data/shared/elements";
import { ITEMS } from "../data/shared/items";
import {
  BenchCard,
  DeckEntry,
  DraftState,
  FactionPack,
  GamePhase,
  GemElement,
  HeroId,
  ItemId,
  PlacedHero,
  PlacedTower,
  ShopState,
  SlotCell,
  SpinResult,
  StageDef,
  SymbolId,
} from "../data/types";
import {
  getBenchCardSellValue,
  getHeroSellValue,
  getShopRerollCost,
  getTowerSellValue,
  REMOVAL_TOKEN_COST,
  REROLL_TOKEN_COST,
} from "../engine/economyEngine";
import { CORNER_INDICES, getEffectiveSpinCost, GRID_COLS } from "../engine/slotEngine";

export type LeftTabId = "slot" | "tax" | "shop" | "deck";

type InspectTarget =
  | { kind: "cell"; index: number }
  | { kind: "symbol"; symbolId: SymbolId; permanentBonus?: number; countdown?: number }
  | { kind: "item"; itemId: ItemId }
  | null;

const ITEM_PHASE_TAGS: Record<ItemId, string> = {
  item_gear: "Quy luật Kỳ · Phí quay & hoàn vốn",
  item_seal: "Pass 4 · Nhân ×2 ô góc lưới 4×5",
  item_magnet: "Pass 0 · Sắp xếp vị trí trên lưới",
  item_ledger: "Pass 4 · Nhân ×2 Vàng lượt cuối Kỳ",
  item_blueprint: "Pass 0 · Tăng trọng số bốc từ Deck",
  item_horn: "Pass 4 · Đếm nhịp mỗi 4 lượt Spin",
  item_insurance: "Pass 4 · Tính tiền theo ô Trống",
  item_conveyor: "Pass 4 · Quét chuỗi 3 ô hàng ngang",
  item_furnace: "Pass 4 · Ngưỡng tổng tài nguyên ≥ 10",
  item_hourglass: "Quy luật Kỳ · +1 lượt Spin tối đa",
  item_guild: "Pass 1 · Cộng Vàng nền cho Nhân sự",
  item_dice: "Pass 0 · Giữ nguyên vị trí tối đa 2 ô",
};

interface LeftPanelProps {
  faction: FactionPack;
  leftTab: LeftTabId;
  phase: GamePhase;
  stage: StageDef;
  gold: number;
  debt: number;
  debtStrikes: number;
  spinsInStage: number;
  maxSpins: number;
  rerollTokens: number;
  removalTokens: number;
  spinAnimSeq: number;
  pendingSymbolChoices: SymbolId[] | null;
  deck: DeckEntry[];
  items: ItemId[];
  grid: SlotCell[];
  lastSpin: SpinResult | null;
  lockedIndices: number[];
  draft: DraftState | null;
  shop: ShopState | null;
  towers: PlacedTower[];
  heroes: PlacedHero[];
  bench: BenchCard[];
  waveClearedWaitingQuota: boolean;
  onSpin: () => void;
  onPickPostSpinSymbol: (id: SymbolId) => void;
  onRerollPostSpinChoices: () => void;
  onSkipPostSpinChoices: () => void;
  onSkipRemainingSpinsToTax: () => void;
  onToggleLockCell: (index: number) => void;
  onPayTax: () => void;
  onDeferDebt: () => void;
  onSellTower: (uid: string) => void;
  onSellHero: (uid: string) => void;
  onSellBenchCard: (uid: string) => void;
  onPickDraftItem: (id: ItemId) => void;
  onBuyHero: (id: HeroId) => void;
  onBuyGem: (el: GemElement) => void;
  onBuyItem: (id: ItemId) => void;
  onBuyRerollToken: () => void;
  onBuyRemovalToken: () => void;
  onRerollShop: () => void;
  onRemoveDeckEntryWithToken: (uid: string) => void;
  onProceedNextStage: () => void;
}

export const LeftPanel: React.FC<LeftPanelProps> = ({
  faction,
  leftTab,
  phase,
  stage,
  gold,
  debt,
  debtStrikes,
  spinsInStage,
  maxSpins,
  rerollTokens,
  removalTokens,
  spinAnimSeq,
  pendingSymbolChoices,
  deck,
  items,
  grid,
  lastSpin,
  lockedIndices,
  draft,
  shop,
  towers,
  heroes,
  bench,
  waveClearedWaitingQuota,
  onSpin,
  onPickPostSpinSymbol,
  onRerollPostSpinChoices,
  onSkipPostSpinChoices,
  onSkipRemainingSpinsToTax,
  onToggleLockCell,
  onPayTax,
  onDeferDebt,
  onSellTower,
  onSellHero,
  onSellBenchCard,
  onPickDraftItem,
  onBuyHero,
  onBuyGem,
  onBuyItem,
  onBuyRerollToken,
  onBuyRemovalToken,
  onRerollShop,
  onRemoveDeckEntryWithToken,
  onProceedNextStage,
}) => {
  const [leverPulled, setLeverPulled] = useState(false);
  const [hoveredItemDesc, setHoveredItemDesc] = useState<string>("Click vào Ô 4×5 hoặc Item để soi chi tiết");
  const [inspected, setInspected] = useState<InspectTarget>(null);

  useEffect(() => {
    setInspected(null);
  }, [leftTab]);

  const toggleInspect = (target: InspectTarget) => {
    setInspected((prev) => {
      if (!prev || !target || prev.kind !== target.kind) return target;
      if (target.kind === "cell" && prev.kind === "cell" && prev.index === target.index) return null;
      if (target.kind === "symbol" && prev.kind === "symbol" && prev.symbolId === target.symbolId) return null;
      if (target.kind === "item" && prev.kind === "item" && prev.itemId === target.itemId) return null;
      return target;
    });
  };

  const hasSeal = items.includes("item_seal");
  const hasDice = items.includes("item_dice");
  const hasInsurance = items.includes("item_insurance");

  const renderInspectCard = () => {
    if (!inspected) return null;

    if (inspected.kind === "item") {
      const it = ITEMS[inspected.itemId];
      const impact = lastSpin?.itemImpacts?.find((x) => x.itemId === inspected.itemId);
      const owned = items.includes(inspected.itemId);
      return (
        <div className="inspect-card">
          <div className="inspect-header">
            <span style={{ display: "flex", alignItems: "center", gap: 6 }}>
              <span style={{ fontSize: 16 }}>{it.icon}</span>
              <strong style={{ color: "#fde68a", fontSize: 12 }}>{it.name}</strong>
              <span className="pill" style={{ fontSize: 9, padding: "1px 5px" }}>
                {owned ? "Đang sở hữu" : `Giá ${it.cost}G`}
              </span>
            </span>
            <button type="button" className="info-mini-btn" onClick={() => setInspected(null)}>
              ✕
            </button>
          </div>
          <div style={{ fontSize: 10, color: "#7dd3fc" }}>{ITEM_PHASE_TAGS[inspected.itemId]}</div>
          <div style={{ color: "#f4ede2", lineHeight: 1.35 }}>{it.desc}</div>
          {impact && (
            <div style={{ fontSize: 10, color: "#4ade80", borderTop: "1px solid #4a392c", paddingTop: 4 }}>
              Lượt vừa rồi: <strong>{impact.label}</strong>
            </div>
          )}
        </div>
      );
    }

    if (inspected.kind === "symbol") {
      const s = SYMBOLS[inspected.symbolId];
      const perm = inspected.permanentBonus ?? 0;
      const cd = inspected.countdown ?? 0;
      const baseSummary = [
        s.baseGold > 0 ? `+${s.baseGold}G` : "",
        s.baseWood > 0 ? `+${s.baseWood} Gỗ` : "",
        s.baseStone > 0 ? `+${s.baseStone} Đá` : "",
        s.baseMana > 0 ? `+${s.baseMana} Mana` : "",
      ]
        .filter(Boolean)
        .join(" · ");

      return (
        <div className="inspect-card">
          <div className="inspect-header">
            <span style={{ display: "flex", alignItems: "center", gap: 6 }}>
              <img className="pixel" src={`/assets/${s.assetKey}.png`} width={26} height={26} alt={s.name} />
              <strong style={{ color: "#fde68a", fontSize: 12 }}>{s.name}</strong>
              <span className="pill" style={{ fontSize: 9, padding: "1px 5px" }}>
                {s.rarity}
              </span>
            </span>
            <button type="button" className="info-mini-btn" onClick={() => setInspected(null)}>
              ✕
            </button>
          </div>
          <div style={{ fontSize: 10, color: "#93c5fd" }}>
            Sản lượng nền: <strong>{baseSummary || "Kích hoạt đặc biệt"}</strong>
            {perm > 0 && <span style={{ color: "#4ade80", marginLeft: 6 }}>· Tích lũy +{perm}G</span>}
            {cd > 0 && <span style={{ color: "#7dd3fc", marginLeft: 6 }}>· Còn ⏳{cd} lượt</span>}
          </div>
          <div style={{ color: "#f4ede2", lineHeight: 1.35 }}>{s.synergyDesc}</div>
        </div>
      );
    }

    const cell = grid[inspected.index];
    if (!cell) return null;
    const isCorner = CORNER_INDICES.has(cell.index);
    const isLocked = lockedIndices.includes(cell.index);

    if (!cell.symbolId) {
      return (
        <div className="inspect-card">
          <div className="inspect-header">
            <strong style={{ color: "#cbd5e1" }}>
              Ô trống #{cell.index + 1} {isCorner ? "(Ô Góc)" : ""}
            </strong>
            <button type="button" className="info-mini-btn" onClick={() => setInspected(null)}>
              ✕
            </button>
          </div>
          <div style={{ fontSize: 10, color: "#a89984", lineHeight: 1.35 }}>
            {hasInsurance
              ? "Bảo Hiểm Ô Trống đang hoạt động: mỗi ô trống hoàn +1G cuối lượt Spin."
              : "Ô trống chưa có Symbol (sẽ được lấp dần khi bạn nạp thêm Symbol vào Deck)."}
            {hasSeal && isCorner ? " Con Dấu Thành Chủ sẽ ×2 sản lượng nếu có Symbol rơi vào góc này." : ""}
          </div>
        </div>
      );
    }

    const def = SYMBOLS[cell.symbolId];
    const payoutParts = [
      cell.gold > 0 ? `+${cell.gold}G` : "",
      cell.wood > 0 ? `+${cell.wood} Gỗ` : "",
      cell.stone > 0 ? `+${cell.stone} Đá` : "",
      cell.mana > 0 ? `+${cell.mana} Mana` : "",
    ]
      .filter(Boolean)
      .join(" · ");

    return (
      <div className="inspect-card">
        <div className="inspect-header">
          <span style={{ display: "flex", alignItems: "center", gap: 6 }}>
            <img className="pixel" src={`/assets/${def.assetKey}.png`} width={28} height={28} alt={def.name} />
            <strong style={{ color: "#fde68a", fontSize: 12 }}>{def.name}</strong>
            <span className="pill" style={{ fontSize: 9, padding: "1px 5px" }}>
              {def.rarity}
            </span>
          </span>
          <div style={{ display: "flex", alignItems: "center", gap: 4 }}>
            {hasDice && (
              <button
                type="button"
                className="info-mini-btn"
                onClick={() => onToggleLockCell(cell.index)}
              >
                {isLocked ? "🔓 Bỏ khóa" : "🔒 Khóa ô"}
              </button>
            )}
            <button type="button" className="info-mini-btn" onClick={() => setInspected(null)}>
              ✕
            </button>
          </div>
        </div>
        <div style={{ color: "#f4ede2", fontSize: 10, lineHeight: 1.35 }}>{def.synergyDesc}</div>
        <div style={{ borderTop: "1px solid #4a392c", paddingTop: 4, display: "flex", flexDirection: "column", gap: 2 }}>
          <div style={{ fontSize: 10, color: "#f8d878", fontWeight: 700 }}>
            Chi tiết tính lượt vừa rồi ({payoutParts || "+0"}):
          </div>
          {cell.breakdown && cell.breakdown.length > 0 ? (
            <ul className="inspect-list">
              {cell.breakdown.map((line, idx) => (
                <li key={idx}>{line}</li>
              ))}
            </ul>
          ) : (
            <div style={{ fontSize: 10, color: "#a89984" }}>Chưa có biến động phụ trên ô này.</div>
          )}
        </div>
      </div>
    );
  };

  const effectiveCost = getEffectiveSpinCost(stage.spinCost, items, gold);
  const spinsLeft = Math.max(0, maxSpins - spinsInStage);
  const canSpin =
    (phase === "PREP" || phase === "WAVE") &&
    spinsLeft > 0 &&
    pendingSymbolChoices === null &&
    gold >= effectiveCost;

  const triggerPull = () => {
    if (!canSpin || leverPulled) return;
    setLeverPulled(true);
    setTimeout(() => {
      setLeverPulled(false);
      onSpin();
    }, 170);
  };

  if (leftTab === "slot") {
    const totalDue = stage.taxDue + debt;
    return (
      <div style={{ display: "flex", flexDirection: "column", justifyContent: "space-between", height: "100%", gap: 7, overflowY: "auto" }}>
        <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", borderBottom: "1px solid #4a392c", paddingBottom: 5, fontSize: 12, fontFamily: "ui-monospace, monospace" }}>
          <span style={{ fontWeight: 800, color: "#f8d878" }}>🎰 MÁY QUAY 4×5</span>
          <span className="pill pill-spin" style={{ fontSize: 10 }}>
            Còn {spinsLeft}/{maxSpins} · {spinsLeft === 0 ? "HẾT LƯỢT" : effectiveCost === 0 ? "0G" : `-${effectiveCost}G`}
          </span>
        </div>

        {waveClearedWaitingQuota && spinsLeft > 0 && (
          <div style={{ padding: "6px 8px", borderRadius: 6, background: "#451a03", border: "1px solid #f59e0b", color: "#fde68a", fontSize: 11, fontFamily: "ui-monospace, monospace", display: "flex", justifyContent: "space-between", alignItems: "center", gap: 6 }}>
            <span>⚠️ Quái đã hết! Quay nốt {spinsLeft} lượt (1G/lượt).</span>
            {gold >= totalDue && !pendingSymbolChoices && (
              <button type="button" className="btn btn-green" style={{ fontSize: 10, padding: "3px 7px" }} onClick={onSkipRemainingSpinsToTax}>
                Đóng Tax ngay
              </button>
            )}
          </div>
        )}

        <div className="slot-machine-row">
          <div className="slot-board-wrap bevel">
            {lastSpin && lastSpin.links.length > 0 && (
              <svg
                viewBox="0 0 500 400"
                style={{ position: "absolute", inset: 6, width: "calc(100% - 12px)", height: "calc(100% - 12px)", pointerEvents: "none", zIndex: 3 }}
              >
                {lastSpin.links.map((lk, idx) => {
                  const x1 = lk.from[0] * 100 + 50;
                  const y1 = lk.from[1] * 100 + 50;
                  const x2 = lk.to[0] * 100 + 50;
                  const y2 = lk.to[1] * 100 + 50;
                  const mx = (x1 + x2) / 2;
                  const my = (y1 + y2) / 2;
                  return (
                    <g key={idx}>
                      <line x1={x1} y1={y1} x2={x2} y2={y2} stroke="#fbbf24" strokeWidth={5} strokeDasharray="8 5" opacity={0.88} />
                      <rect x={mx - 30} y={my - 11} width={60} height={22} rx={4} fill="#17110d" stroke="#fbbf24" strokeWidth={2} />
                      <text x={mx} y={my + 4} textAnchor="middle" fill="#fde047" fontSize={11} fontFamily="monospace" fontWeight="bold">
                        {lk.label}
                      </text>
                    </g>
                  );
                })}
              </svg>
            )}

            <div className="slot-grid">
              {grid.map((cell, i) => {
                const isCorner = hasSeal && CORNER_INDICES.has(i);
                const isLocked = lockedIndices.includes(i);
                const isInspected = inspected?.kind === "cell" && inspected.index === i;
                const colDelay = `${(i % GRID_COLS) * 40}ms`;
                if (!cell.symbolId) {
                  return (
                    <button
                      key={`${spinAnimSeq}_${i}`}
                      type="button"
                      className={`slot-cell empty ${isCorner ? "corner" : ""} ${isInspected ? "selected-inspect" : ""}`}
                      title={`Ô trống #${i + 1} (Click để xem chi tiết)`}
                      onClick={() => toggleInspect({ kind: "cell", index: i })}
                    >
                      {isCorner ? "×2" : "·"}
                    </button>
                  );
                }
                const def = SYMBOLS[cell.symbolId];
                const stateCls = cell.destroyed ? "destroyed" : cell.transformed ? "transformed" : "";
                return (
                  <button
                    key={`${spinAnimSeq}_${i}`}
                    type="button"
                    className={`slot-cell reel-drop ${isCorner ? "corner" : ""} ${isLocked ? "locked" : ""} ${isInspected ? "selected-inspect" : ""} ${stateCls}`}
                    style={{ animationDelay: colDelay }}
                    title={`${def.name}: ${def.synergyDesc} (Click để soi công thức)`}
                    onClick={() => toggleInspect({ kind: "cell", index: i })}
                  >
                    {cell.badge ? (
                      <span className="cell-badge-tl">{cell.badge}</span>
                    ) : cell.countdown > 0 ? (
                      <span className="cell-badge-tl">⏳{cell.countdown}</span>
                    ) : isCorner ? (
                      <span className="cell-badge-tl" style={{ color: "#fbbf24" }}>×2</span>
                    ) : null}

                    {isLocked ? (
                      <span className="cell-badge-tr">🔒</span>
                    ) : cell.permanentBonus > 0 ? (
                      <span className="cell-badge-tr">+{cell.permanentBonus}</span>
                    ) : null}

                    <img className="pixel" src={`/assets/${def.assetKey}.png`} width={28} height={28} alt={def.name} />
                    <span style={{ fontSize: 8, fontFamily: "ui-monospace, monospace", fontWeight: 700, color: "#fde68a", lineHeight: 1.1 }}>
                      {cell.gold > 0 ? `+${cell.gold}G` : def.shortLabel}
                    </span>
                  </button>
                );
              })}
            </div>
          </div>

          <div className="lever-col">
            <button
              type="button"
              className="lever-btn"
              disabled={!canSpin}
              onClick={triggerPull}
              title={
                pendingSymbolChoices
                  ? "Hãy chọn hoặc bỏ qua 1 Symbol bên dưới trước!"
                  : spinsLeft === 0
                    ? "Đã hết lượt quay trong Kỳ này — hãy gọi Wave!"
                    : "Kéo cần gạt quay 4×5"
              }
            >
              <div className={`lever-shaft ${leverPulled ? "pulled" : ""}`} />
              <div className={`lever-ball ${leverPulled ? "pulled" : ""}`} />
              <div className="lever-cost">
                {spinsLeft === 0 ? "0/N" : effectiveCost === 0 ? "FREE" : `-${effectiveCost}G`}
              </div>
            </button>
            <span style={{ fontSize: 9, fontFamily: "ui-monospace, monospace", color: "#a89984" }}>
              {spinsLeft === 0 ? "GỌI WAVE" : "GẠT"}
            </span>
          </div>
        </div>

        {/* Post-Spin 3-Symbol Draft directly inside LbaL loop */}
        {pendingSymbolChoices && (
          <div className="post-spin-picker">
            <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", fontSize: 11, fontFamily: "ui-monospace, monospace" }}>
              <strong style={{ color: "#fde68a" }}>✨ CHỌN 1 SYMBOL NẠP VÀO DECK</strong>
              <div style={{ display: "flex", gap: 4 }}>
                <button
                  type="button"
                  className="btn btn-blue"
                  style={{ padding: "2px 7px", fontSize: 10 }}
                  disabled={rerollTokens <= 0}
                  onClick={onRerollPostSpinChoices}
                >
                  🎲 Đổi ({rerollTokens})
                </button>
                <button
                  type="button"
                  className="btn"
                  style={{ padding: "2px 7px", fontSize: 10 }}
                  onClick={onSkipPostSpinChoices}
                >
                  ⏭ Bỏ qua
                </button>
              </div>
            </div>
            <div className="picker-grid">
              {pendingSymbolChoices.map((sid) => {
                const s = SYMBOLS[sid];
                return (
                  <div key={sid} style={{ position: "relative", display: "flex" }}>
                    <button
                      type="button"
                      className="picker-card"
                      style={{ flex: 1 }}
                      title={s.synergyDesc}
                      onClick={() => onPickPostSpinSymbol(sid)}
                    >
                      <img className="pixel" src={`/assets/${s.assetKey}.png`} width={26} height={26} alt={s.name} />
                      <strong style={{ fontSize: 10, color: "#fde68a" }}>{s.name}</strong>
                      <span style={{ fontSize: 9, color: "#cbd5e1", lineHeight: 1.2 }}>{s.shortLabel} · {s.rarity}</span>
                    </button>
                    <button
                      type="button"
                      className="info-mini-btn"
                      style={{ position: "absolute", top: 3, right: 3, padding: "0 4px" }}
                      title="Soi chi tiết Symbol này trước khi chọn"
                      onClick={(e) => {
                        e.stopPropagation();
                        toggleInspect({ kind: "symbol", symbolId: sid });
                      }}
                    >
                      ⓘ
                    </button>
                  </div>
                );
              })}
            </div>
          </div>
        )}

        {renderInspectCard()}

        {/* Event Log + Spin Summary */}
        <div style={{ fontSize: 10, fontFamily: "ui-monospace, monospace", padding: "5px 8px", borderRadius: 6, background: "#15110f", border: "1px solid #3d2f24", color: "#86efac", display: "flex", flexDirection: "column", gap: 2 }}>
          <div>{lastSpin ? lastSpin.summary : "Kéo cần gạt (1G/lượt) để quay 20 ô kiếm Tài nguyên & Trụ!"}</div>
          {lastSpin && lastSpin.events.length > 0 && (
            <div style={{ color: "#fde68a", fontSize: 10 }}>
              {lastSpin.events.slice(0, 2).map((ev, i) => (
                <div key={i}>{ev.message}</div>
              ))}
            </div>
          )}
        </div>

        {/* Dedicated Items Bar */}
        <div style={{ borderRadius: 8, border: "1px solid #7c6137", background: "#16110f", padding: 7, display: "flex", flexDirection: "column", gap: 4 }}>
          <div style={{ display: "flex", justifyContent: "space-between", fontSize: 10, fontFamily: "ui-monospace, monospace" }}>
            <span style={{ fontWeight: 700, color: "#e5c176" }}>⚙️ ITEMS ({items.length}/8)</span>
            <span style={{ color: "#fde68a", maxWidth: 190, overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
              {hoveredItemDesc}
            </span>
          </div>
          <div className="items-tray">
            {Array.from({ length: 8 }, (_, idx) => {
              const id = items[idx];
              if (!id) return <div key={idx} className="item-slot empty" />;
              const it = ITEMS[id];
              const isInspectedItem = inspected?.kind === "item" && inspected.itemId === id;
              return (
                <button
                  key={id}
                  type="button"
                  className={`item-slot ${isInspectedItem ? "selected-inspect" : ""}`}
                  title={`${it.name}: ${it.desc} (Click để soi chi tiết)`}
                  onMouseEnter={() => setHoveredItemDesc(`${it.name}: ${it.desc}`)}
                  onClick={() => toggleInspect({ kind: "item", itemId: id })}
                >
                  {it.icon}
                </button>
              );
            })}
          </div>
        </div>
      </div>
    );
  }

  if (leftTab === "tax") {
    const totalDue = stage.taxDue + debt;
    const canPay = gold >= totalDue;

    return (
      <div style={{ display: "flex", flexDirection: "column", gap: 8, height: "100%", overflowY: "auto" }}>
        <div style={{ fontFamily: "ui-monospace, monospace", fontWeight: 800, fontSize: 12, color: "#f8d878", borderBottom: "1px solid #4a392c", paddingBottom: 6 }}>
          📜 SỔ THUẾ, BÁN THÁO 50% &amp; THƯỞNG ITEM
        </div>

        <div className="parchment-card" style={{ display: "flex", flexDirection: "column", gap: 6 }}>
          <div style={{ display: "flex", justifyContent: "space-between" }}>
            <span>Thuế Kỳ {stage.stage}:</span>
            <strong>{stage.taxDue}G</strong>
          </div>
          {debt > 0 && (
            <div style={{ display: "flex", justifyContent: "space-between", color: "#991b1b" }}>
              <span>Nợ cũ (+20% lãi):</span>
              <strong>{debt}G</strong>
            </div>
          )}
          <div style={{ display: "flex", justifyContent: "space-between", borderTop: "1px solid #bfa982", paddingTop: 4 }}>
            <span>Tổng phải nộp:</span>
            <strong style={{ color: "#991b1b" }}>{totalDue}G</strong>
          </div>
          <div style={{ display: "flex", justifyContent: "space-between" }}>
            <span>Vàng hiện có:</span>
            <strong style={{ color: canPay ? "#166534" : "#b45309" }}>{gold}G</strong>
          </div>
          <div style={{ display: "flex", justifyContent: "space-between" }}>
            <span>Cảnh báo Nợ:</span>
            <strong>{debtStrikes} / 3 kỳ</strong>
          </div>

          {phase === "TAX" ? (
            <div style={{ display: "flex", flexDirection: "column", gap: 6, marginTop: 4 }}>
              <button type="button" className="btn btn-green" disabled={!canPay} onClick={onPayTax}>
                ✓ NỘP THUẾ {totalDue}G (+1 🎲 &amp; +1 ✂️ Token!)
              </button>
              {!canPay && (
                <button type="button" className="btn btn-amber" onClick={onDeferDebt}>
                  {debtStrikes >= 2
                    ? "⚠️ GHI NỢ LẦN 3 = THUA CUỘC!"
                    : `GHI NỢ +20% (Thiếu ${totalDue - gold}G → Nợ ${Math.ceil((totalDue - gold) * 1.2)}G)`}
                </button>
              )}
            </div>
          ) : (
            <div style={{ fontSize: 11, color: "#6b5742" }}>
              Màn đóng Thuế mở sau khi dọn sạch Wave {stage.stage} &amp; hoàn tất Spin.
            </div>
          )}
        </div>

        {(phase === "TAX" || phase === "PREP") && (towers.length > 0 || bench.length > 0 || heroes.length > 1) && (
          <div style={{ borderRadius: 8, border: "1px solid #7f1d1d", background: "#261618", padding: 8, display: "flex", flexDirection: "column", gap: 5 }}>
            <div style={{ fontSize: 11, fontWeight: 700, color: "#fca5a5" }}>
              🔥 BÁN THÁO KHẨN CẤP (50% GIÁ)
            </div>
            <div style={{ display: "flex", flexWrap: "wrap", gap: 4 }}>
              {towers.map((t) => (
                <button key={t.uid} type="button" className="btn btn-red" style={{ fontSize: 10 }} onClick={() => onSellTower(t.uid)}>
                  {TOWERS[t.towerId].name} ★{t.star} (+{getTowerSellValue(t)}G)
                </button>
              ))}
              {bench.map((c) => (
                <button key={c.uid} type="button" className="btn btn-red" style={{ fontSize: 10 }} onClick={() => onSellBenchCard(c.uid)}>
                  Bench {c.kind === "TOWER" ? TOWERS[c.towerId].name : HEROES[c.heroId].name} (+{getBenchCardSellValue(c)}G)
                </button>
              ))}
              {heroes.length > 1 &&
                heroes.slice(1).map((h) => (
                  <button key={h.uid} type="button" className="btn btn-red" style={{ fontSize: 10 }} onClick={() => onSellHero(h.uid)}>
                    {HEROES[h.heroId].name} (+{getHeroSellValue(h)}G)
                  </button>
                ))}
            </div>
          </div>
        )}

        {phase === "DRAFT" && draft && (
          <div style={{ borderRadius: 8, border: "1px solid #c89d45", background: "#2a211b", padding: 8, display: "flex", flexDirection: "column", gap: 6 }}>
            <div style={{ fontSize: 11, fontWeight: 700, color: "#fde68a" }}>
              ⚙️ ĐÃ NHẬN +1 🎲 REROLL &amp; +1 ✂️ REMOVAL TOKEN! CHỌN 1 ITEM VÒNG QUAY:
            </div>
            {draft.items.map((id) => {
              const it = ITEMS[id];
              return (
                <div key={id} style={{ display: "flex", gap: 4, alignItems: "stretch" }}>
                  <button
                    type="button"
                    className="btn"
                    style={{ textAlign: "left", flex: 1 }}
                    onClick={() => onPickDraftItem(id)}
                  >
                    {it.icon} <strong>{it.name}</strong> — {it.desc}
                  </button>
                  <button
                    type="button"
                    className="info-mini-btn"
                    title="Soi phase kích hoạt Item này"
                    onClick={() => toggleInspect({ kind: "item", itemId: id })}
                  >
                    ⓘ
                  </button>
                </div>
              );
            })}
          </div>
        )}

        {renderInspectCard()}
      </div>
    );
  }

  if (leftTab === "shop") {
    const rerollCost = shop ? getShopRerollCost(shop.rerollCount) : 5;
    return (
      <div style={{ display: "flex", flexDirection: "column", gap: 8, height: "100%", overflowY: "auto" }}>
        <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", borderBottom: "1px solid #4a392c", paddingBottom: 6, fontSize: 12, fontFamily: "ui-monospace, monospace" }}>
          <span style={{ fontWeight: 800, color: "#f8d878" }}>💰 SHOP THÀNH PHỐ</span>
          {phase === "SHOP" && (
            <button type="button" className="btn btn-blue" disabled={gold < rerollCost} onClick={onRerollShop}>
              🎲 Reroll Shop ({rerollCost}G)
            </button>
          )}
        </div>

        {phase !== "SHOP" || !shop ? (
          <div className="parchment-card">
            Shop Thành Phố sẽ mở ngay sau màn Đóng Thuế &amp; chọn Item của Kỳ {stage.stage}!
          </div>
        ) : (
          <>
            <div className="parchment-card" style={{ display: "flex", flexDirection: "column", gap: 5 }}>
              <strong>🎟️ TOKEN QUẢN LÝ DECK</strong>
              <div style={{ display: "flex", gap: 6 }}>
                <button type="button" className="btn btn-blue" style={{ flex: 1 }} disabled={gold < REROLL_TOKEN_COST} onClick={onBuyRerollToken}>
                  +1 🎲 Reroll ({REROLL_TOKEN_COST}G)
                </button>
                <button type="button" className="btn btn-red" style={{ flex: 1 }} disabled={gold < REMOVAL_TOKEN_COST} onClick={onBuyRemovalToken}>
                  +1 ✂️ Removal ({REMOVAL_TOKEN_COST}G)
                </button>
              </div>
            </div>

            <div className="parchment-card" style={{ display: "flex", flexDirection: "column", gap: 5 }}>
              <strong>⚔️ CHIÊU MỘ HERO (VÀO BENCH)</strong>
              {shop.heroes.map((hid, idx) => {
                const h = HEROES[hid];
                const canBuy = gold >= h.shopCost && bench.length < 8;
                return (
                  <div key={`${hid}_${idx}`} style={{ display: "flex", justifyContent: "space-between", alignItems: "center", gap: 6 }}>
                    <span style={{ display: "flex", alignItems: "center", gap: 6 }}>
                      <img className="pixel" src={`/assets/${h.assetKey}.png`} width={22} height={22} alt={h.name} />
                      <span>{h.name} ★1</span>
                    </span>
                    <button type="button" className="btn btn-amber" disabled={!canBuy} onClick={() => onBuyHero(hid)}>
                      Mua {h.shopCost}G
                    </button>
                  </div>
                );
              })}
            </div>

            <div className="parchment-card" style={{ display: "flex", flexDirection: "column", gap: 5 }}>
              <strong>💎 NGỌC THUỘC TÍNH</strong>
              {shop.gems.map((gid, idx) => {
                const g = ELEMENTS[gid];
                return (
                  <div key={`${gid}_${idx}`} style={{ display: "flex", justifyContent: "space-between", alignItems: "center", gap: 6 }}>
                    <span title={g.shortDesc} style={{ display: "flex", alignItems: "center", gap: 6 }}>
                      <img className="pixel" src={`/assets/${g.assetKey}.png`} width={20} height={20} alt={g.name} />
                      <span>{g.name}</span>
                    </span>
                    <button type="button" className="btn btn-blue" disabled={gold < g.shopCost} onClick={() => onBuyGem(gid)}>
                      Mua {g.shopCost}G
                    </button>
                  </div>
                );
              })}
            </div>

            {shop.items.length > 0 && (
              <div className="parchment-card" style={{ display: "flex", flexDirection: "column", gap: 5 }}>
                <strong>⚙️ ITEM VÒNG QUAY</strong>
                {shop.items.map((iid) => {
                  const it = ITEMS[iid];
                  const owned = items.includes(iid);
                  return (
                    <div key={iid} style={{ display: "flex", justifyContent: "space-between", alignItems: "center", gap: 6 }}>
                      <button
                        type="button"
                        style={{ background: "transparent", border: "none", padding: 0, textAlign: "left", color: "inherit", font: "inherit", cursor: "pointer" }}
                        title="Click để soi chi tiết Item"
                        onClick={() => toggleInspect({ kind: "item", itemId: iid })}
                      >
                        {it.icon} <u>{it.name}</u>
                      </button>
                      <button type="button" className="btn btn-amber" disabled={owned || gold < it.cost || items.length >= 8} onClick={() => onBuyItem(iid)}>
                        {owned ? "Đã có" : `Mua ${it.cost}G`}
                      </button>
                    </div>
                  );
                })}
              </div>
            )}

            {renderInspectCard()}

            <button type="button" className="btn btn-green" style={{ padding: "9px 12px" }} onClick={onProceedNextStage}>
              ▶ SANG KỲ {stage.stage + 1}
            </button>
          </>
        )}
      </div>
    );
  }

  // DECK tab — shows per-instance permanentBonus, countdown & Removal Token delete anytime!
  return (
    <div style={{ display: "flex", flexDirection: "column", gap: 8, height: "100%", overflowY: "auto" }}>
      <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", borderBottom: "1px solid #4a392c", paddingBottom: 6, fontSize: 12, fontFamily: "ui-monospace, monospace" }}>
        <span style={{ fontWeight: 800, color: "#f8d878" }}>📖 DECK 4×5 ({deck.length}/20 Ô)</span>
        <span className="pill" style={{ fontSize: 10 }}>✂️ Removal: {removalTokens}</span>
      </div>
      <div style={{ fontSize: 11, fontFamily: "ui-monospace, monospace", color: "#86efac", background: "#162b21", border: "1px solid #34d399", borderRadius: 6, padding: "6px 8px" }}>
        <strong>{faction.passiveName}:</strong> {faction.passiveDesc}
      </div>
      {renderInspectCard()}
      <div style={{ display: "flex", flexDirection: "column", gap: 4 }}>
        {deck.map((entry) => {
          const s = SYMBOLS[entry.symbolId];
          const isInspectedSym = inspected?.kind === "symbol" && inspected.symbolId === entry.symbolId;
          return (
            <div
              key={entry.uid}
              onClick={() =>
                toggleInspect({
                  kind: "symbol",
                  symbolId: entry.symbolId,
                  permanentBonus: entry.permanentBonus,
                  countdown: entry.countdown,
                })
              }
              style={{
                padding: "4px 7px",
                borderRadius: 6,
                background: isInspectedSym ? "#3a2e22" : "#2a221d",
                border: isInspectedSym ? "1px solid #fde047" : "1px solid #5e4830",
                display: "flex",
                justifyContent: "space-between",
                alignItems: "center",
                fontSize: 11,
                gap: 6,
                cursor: "pointer",
              }}
            >
              <span style={{ display: "flex", alignItems: "center", gap: 6 }}>
                <img className="pixel" src={`/assets/${s.assetKey}.png`} width={20} height={20} alt={s.name} />
                <span>
                  <strong>{s.name}</strong>
                  {entry.permanentBonus > 0 && <span style={{ color: "#4ade80", marginLeft: 4 }}>+{entry.permanentBonus}G</span>}
                  {entry.countdown > 0 && <span style={{ color: "#7dd3fc", marginLeft: 4 }}>⏳{entry.countdown}</span>}
                </span>
              </span>
              <button
                type="button"
                className="btn btn-red"
                style={{ padding: "2px 6px", fontSize: 10 }}
                disabled={removalTokens <= 0 || deck.length <= 4}
                title={removalTokens <= 0 ? "Hết Removal Token" : "Dùng 1 Removal Token để xóa vĩnh viễn Symbol này"}
                onClick={(e) => {
                  e.stopPropagation();
                  onRemoveDeckEntryWithToken(entry.uid);
                }}
              >
                ✂️ Xóa
              </button>
            </div>
          );
        })}
      </div>
    </div>
  );
};
