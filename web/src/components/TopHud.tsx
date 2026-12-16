import React from "react";
import { FactionPack, StageDef } from "../data/types";

interface TopHudProps {
  faction: FactionPack;
  stage: StageDef;
  gold: number;
  wood: number;
  stone: number;
  mana: number;
  cityHp: number;
  maxCityHp: number;
  heroCount: number;
  maxHeroes: number;
  spinsLeft: number;
  maxSpins: number;
  rerollTokens: number;
  removalTokens: number;
  debt: number;
  debtStrikes: number;
  fastForward: boolean;
  muted: boolean;
  onToggleFastForward: () => void;
  onToggleMute: () => void;
}

export const TopHud: React.FC<TopHudProps> = ({
  faction,
  stage,
  gold,
  wood,
  stone,
  mana,
  cityHp,
  maxCityHp,
  heroCount,
  maxHeroes,
  spinsLeft,
  maxSpins,
  rerollTokens,
  removalTokens,
  debt,
  debtStrikes,
  fastForward,
  muted,
  onToggleFastForward,
  onToggleMute,
}) => {
  const totalTax = stage.taxDue + debt;
  const stagesToBoss = stage.stage <= 3 ? 3 - stage.stage : 6 - stage.stage;
  const bossText =
    stage.stage === 3
      ? "BOSS ORC KỲ NÀY!"
      : stage.stage === 6
        ? "FINAL BOSS RỒNG!"
        : `Boss: ${stagesToBoss} kỳ`;

  return (
    <header className="top-hud bevel">
      <div className="hud-group">
        <span className="pill pill-gold">
          {faction.paletteBadge} · KỲ {stage.stage}/6
        </span>
        <span style={{ color: "#fde047", fontWeight: 700, display: "inline-flex", alignItems: "center", gap: 4 }}>
          <img className="pixel" src="/assets/symbols/sym_coin.png" width={14} height={14} alt="Vàng" />
          {gold}G
        </span>
        <span style={{ color: "#fb7185", fontWeight: 700 }}>
          ❤️ {cityHp}/{maxCityHp}
        </span>
        <span style={{ color: "#7dd3fc", fontWeight: 700 }}>
          ⚔️ Hero {heroCount}/{maxHeroes}
        </span>
        <span style={{ color: "#cbd5e1", display: "inline-flex", alignItems: "center", gap: 6 }}>
          <span style={{ display: "inline-flex", alignItems: "center", gap: 3 }}>
            <img className="pixel" src="/assets/symbols/sym_forest.png" width={14} height={14} alt="Gỗ" />
            <strong style={{ color: "#e0a96d" }}>{wood}</strong>
          </span>
          ·
          <span style={{ display: "inline-flex", alignItems: "center", gap: 3 }}>
            <img className="pixel" src="/assets/symbols/sym_quarry.png" width={14} height={14} alt="Đá" />
            <strong style={{ color: "#fff" }}>{stone}</strong>
          </span>
          ·
          <span style={{ display: "inline-flex", alignItems: "center", gap: 3 }}>
            <img className="pixel" src="/assets/symbols/sym_mana.png" width={14} height={14} alt="Mana" />
            <strong style={{ color: "#5eead4" }}>{mana}</strong>
          </span>
        </span>
      </div>

      <div className="hud-group">
        <span
          className="pill pill-spin"
          style={spinsLeft === 0 ? { borderColor: "#f59e0b", color: "#fde68a" } : undefined}
        >
          🎰 Còn: {spinsLeft}/{maxSpins}
        </span>
        <span className="pill" title="Reroll Token (🎲) · Removal Token (✂️)">
          🎲{rerollTokens} · ✂️{removalTokens}
        </span>
        <span style={{ color: "#fcd34d" }}>
          📜 Tax: <strong>{totalTax}G</strong>
          {debt > 0 && <span style={{ color: "#f87171" }}> (nợ {debt}G)</span>}
        </span>
        <span style={{ color: "#f87171", fontWeight: 700 }}>😈 {bossText}</span>
        <span className={debtStrikes > 0 ? "pill pill-debt-warn" : "pill"}>
          Nợ {debtStrikes}/3
        </span>
        <button
          type="button"
          className="btn"
          style={fastForward ? { background: "#1d4ed8", borderColor: "#93c5fd" } : undefined}
          onClick={onToggleFastForward}
          title="Tua nhanh 2× khi thủ thành"
        >
          {fastForward ? "⏩ 2×" : "▶ 1×"}
        </button>
        <button type="button" className="btn" onClick={onToggleMute} title="Bật / Tắt âm thanh 8-bit">
          {muted ? "🔇" : "🔊"}
        </button>
      </div>
    </header>
  );
};
