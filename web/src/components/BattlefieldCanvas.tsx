import React, { useEffect, useRef, useState } from "react";
import { ENEMIES, HEROES, TOWERS } from "../data/factions/fantasy_aethel";
import { ELEMENTS } from "../data/shared/elements";
import {
  BenchCard,
  GamePhase,
  GemElement,
  PlacedTower,
  ResourceKey,
  TowerId,
} from "../data/types";
import { getTowerSellValue } from "../engine/economyEngine";
import {
  BUILD_PLOTS,
  MAP_HEIGHT,
  MAP_WIDTH,
  PATH_WAYPOINTS,
  TDSimulation,
} from "../engine/tdEngine";

interface BattlefieldCanvasProps {
  simRef: React.MutableRefObject<TDSimulation>;
  phase: GamePhase;
  slowMo: boolean;
  paused: boolean;
  fastForward: boolean;
  wood: number;
  stone: number;
  mana: number;
  bench: BenchCard[];
  gemBag: GemElement[];
  selectedBenchUid: string | null;
  selectedBuildTower: TowerId | null;
  selectedGemIndex: number | null;
  selectedHeroUid: string | null;
  onBuildBasicTower: (plotId: number, towerId: TowerId) => void;
  onPlaceBenchTower: (plotId: number, benchUid: string) => void;
  onUpgradeBasicTower: (towerUid: string) => void;
  onMergePlacedTowerWithBench: (towerUid: string, benchUid: string) => void;
  onSocketGem: (towerUid: string, gemIndex: number) => void;
  onSellTower: (towerUid: string) => void;
  onMoveHero: (heroUid: string, x: number, y: number) => void;
  onTriggerSkill: (heroUid: string) => void;
  tickVersion: number;
}

const SPRITE_PATHS = [
  "towers/aethel_archer_star1",
  "towers/aethel_catapult_star1",
  "towers/aethel_mage_star1",
  "towers/aethel_barracks_star1",
  "towers/aethel_dragon_spire_star1",
  "towers/aethel_frost_obelisk_star1",
  "towers/aethel_storm_pylon_star1",
  "towers/aethel_tax_bastion_star1",
  "towers/aethel_paladin_keep_star1",
  "env/aethel_battlefield_plate",
  "env/aethel_citadel_gate",
  "env/aethel_portal",
  "heroes/aethel_hero_vanguard",
  "heroes/aethel_hero_lyra",
  "heroes/aethel_hero_sol",
  "heroes/aethel_hero_rogue",
  "heroes/aethel_soldier",
  "enemies/enemy_goblin",
  "enemies/enemy_rebel",
  "enemies/enemy_bat_rider",
  "enemies/enemy_iron_knight",
  "enemies/enemy_dark_mage",
  "enemies/enemy_battering_ram",
  "enemies/enemy_boss_orc",
  "enemies/enemy_boss_dragon",
  "gems/gem_fire",
  "gems/gem_ice",
  "gems/gem_lightning",
  "gems/gem_poison",
  "gems/gem_light",
];

export const BattlefieldCanvas: React.FC<BattlefieldCanvasProps> = ({
  simRef,
  phase,
  slowMo,
  paused,
  fastForward,
  wood,
  stone,
  mana,
  bench,
  selectedBenchUid,
  selectedBuildTower,
  selectedGemIndex,
  selectedHeroUid,
  onBuildBasicTower,
  onPlaceBenchTower,
  onUpgradeBasicTower,
  onMergePlacedTowerWithBench,
  onSocketGem,
  onSellTower,
  onMoveHero,
  onTriggerSkill,
}) => {
  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const imagesRef = useRef<Record<string, HTMLImageElement>>({});
  const [inspectTowerUid, setInspectTowerUid] = useState<string | null>(null);

  useEffect(() => {
    for (const key of SPRITE_PATHS) {
      const img = new Image();
      img.src = `/assets/${key}.png`;
      img.onload = () => {
        imagesRef.current[key] = img;
      };
    }
  }, []);

  useEffect(() => {
    let animId = 0;
    const render = (now: number) => {
      const cvs = canvasRef.current;
      if (cvs) {
        const ctx = cvs.getContext("2d");
        if (ctx) {
          drawBattlefield(ctx, simRef.current, imagesRef.current, now / 1000, slowMo, paused, selectedBuildTower !== null || selectedBenchUid !== null);
        }
      }
      animId = requestAnimationFrame(render);
    };
    animId = requestAnimationFrame(render);
    return () => cancelAnimationFrame(animId);
  }, [simRef, slowMo, paused, selectedBuildTower, selectedBenchUid]);

  const handleCanvasClick = (ev: React.MouseEvent<HTMLCanvasElement>) => {
    const cvs = canvasRef.current;
    if (!cvs) return;
    const rect = cvs.getBoundingClientRect();
    const x = ((ev.clientX - rect.left) / rect.width) * MAP_WIDTH;
    const y = ((ev.clientY - rect.top) / rect.height) * MAP_HEIGHT;

    const sim = simRef.current;

    // 1. Check click on a Build Plot
    const clickedPlot = BUILD_PLOTS.find((p) => Math.hypot(p.x - x, p.y - y) <= 26);
    if (clickedPlot) {
      const occupant = sim.towers.find((t) => t.plotId === clickedPlot.id);
      if (!occupant) {
        setInspectTowerUid(null);
        if (selectedBenchUid) {
          onPlaceBenchTower(clickedPlot.id, selectedBenchUid);
        } else if (selectedBuildTower) {
          onBuildBasicTower(clickedPlot.id, selectedBuildTower);
        }
        return;
      }

      // Occupied plot: socket gem directly if gem selected, otherwise open inspector
      if (selectedGemIndex !== null) {
        onSocketGem(occupant.uid, selectedGemIndex);
        return;
      }
      setInspectTowerUid((prev) => (prev === occupant.uid ? null : occupant.uid));
      return;
    }

    setInspectTowerUid(null);

    // 2. Move selected Hero
    if (selectedHeroUid) {
      onMoveHero(selectedHeroUid, Math.max(40, Math.min(720, x)), Math.max(45, Math.min(400, y)));
    }
  };

  const sim = simRef.current;
  const inspectedTower: PlacedTower | undefined = sim.towers.find((t) => t.uid === inspectTowerUid);
  const inspectedDef = inspectedTower ? TOWERS[inspectedTower.towerId] : null;
  const inspectedUpgrade =
    inspectedTower && inspectedDef && inspectedTower.star < 3
      ? inspectedDef.stars[inspectedTower.star - 1].upgradeCost
      : undefined;

  const canAffordUpgrade = (cost?: Partial<Record<ResourceKey, number>>) =>
    Boolean(cost) &&
    wood >= (cost?.wood ?? 0) &&
    stone >= (cost?.stone ?? 0) &&
    mana >= (cost?.mana ?? 0);

  const matchingBenchCopy =
    inspectedTower && inspectedTower.star < 3
      ? bench.find(
          (b) => b.kind === "TOWER" && b.towerId === inspectedTower.towerId && b.star === inspectedTower.star,
        )
      : undefined;

  const speedBadge = paused
    ? { text: "⏸ PAUSED 0×", bg: "rgba(59, 31, 34, 0.9)", border: "#f87171", color: "#fca5a5" }
    : phase === "WAVE" && slowMo
      ? { text: "⏱ SLOW-MO 0.25× (Mở 5×5)", bg: "rgba(15, 23, 42, 0.88)", border: "#38bdf8", color: "#7dd3fc" }
      : fastForward
        ? { text: "⏩ TỐC ĐỘ 2.0×", bg: "rgba(29, 78, 216, 0.88)", border: "#93c5fd", color: "#dbeafe" }
        : { text: "▶ TỐC ĐỘ 1.0×", bg: "rgba(20, 51, 38, 0.9)", border: "#4ade80", color: "#86efac" };

  return (
    <div className="battlefield-wrap">
      <canvas
        ref={canvasRef}
        width={MAP_WIDTH}
        height={MAP_HEIGHT}
        className="battlefield-canvas pixel"
        onClick={handleCanvasClick}
      />

      <div className="overlay-top-left">
        <span
          style={{
            padding: "4px 9px",
            borderRadius: 6,
            background: speedBadge.bg,
            border: `1px solid ${speedBadge.border}`,
            color: speedBadge.color,
            fontWeight: 800,
          }}
        >
          {speedBadge.text}
        </span>
      </div>

      <div className="overlay-top-right">
        {sim.heroes.map((h) => {
          const def = HEROES[h.heroId];
          const ready = h.downedTimer <= 0 && h.skillCooldown <= 0 && phase === "WAVE";
          return (
            <button
              key={h.uid}
              type="button"
              className="hero-skill-btn"
              disabled={!ready}
              onClick={() => onTriggerSkill(h.uid)}
              title={def.skillDesc}
            >
              ⚔️ {def.skillName}
              {h.downedTimer > 0
                ? ` (${Math.ceil(h.downedTimer)}s)`
                : h.skillCooldown > 0
                  ? ` (${Math.ceil(h.skillCooldown)}s)`
                  : ""}
            </button>
          );
        })}
      </div>

      {inspectedTower && inspectedDef && (
        <div className="inspector-popover">
          <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: 6 }}>
            <strong style={{ color: "#fde68a" }}>
              {inspectedDef.name} {"★".repeat(inspectedTower.star)} ({inspectedDef.damageType})
            </strong>
            <button type="button" className="btn" style={{ padding: "2px 6px" }} onClick={() => setInspectTowerUid(null)}>
              ✕
            </button>
          </div>
          <div style={{ fontSize: 11, color: "#cbd5e1", marginBottom: 6 }}>
            {inspectedDef.specialDesc} {inspectedTower.star === 3 ? `· ★3: ${inspectedDef.star3Passive}` : ""}
          </div>
          <div style={{ fontSize: 11, color: "#93c5fd", marginBottom: 8 }}>
            Ngọc đã khảm ({inspectedTower.gems.length}/{inspectedTower.star >= 2 ? 2 : 1}):{" "}
            {inspectedTower.gems.length === 0
              ? "Chưa có (chọn Ngọc ở Tab 💎 rồi click Trụ)"
              : inspectedTower.gems.map((g) => ELEMENTS[g].name).join(" + ")}
          </div>
          <div style={{ display: "flex", flexWrap: "wrap", gap: 6 }}>
            {inspectedDef.category === "BASIC" && inspectedTower.star < 3 && inspectedUpgrade && (
              <button
                type="button"
                className="btn btn-green"
                disabled={!canAffordUpgrade(inspectedUpgrade)}
                onClick={() => onUpgradeBasicTower(inspectedTower.uid)}
              >
                ⬆ Nâng ★{inspectedTower.star + 1} (
                {inspectedUpgrade.wood ? `${inspectedUpgrade.wood} Gỗ ` : ""}
                {inspectedUpgrade.stone ? `${inspectedUpgrade.stone} Đá ` : ""}
                {inspectedUpgrade.mana ? `${inspectedUpgrade.mana} Mana` : ""})
              </button>
            )}
            {inspectedDef.category === "ADVANCED" && inspectedTower.star < 3 && matchingBenchCopy && (
              <button
                type="button"
                className="btn btn-green"
                onClick={() => onMergePlacedTowerWithBench(inspectedTower.uid, matchingBenchCopy.uid)}
              >
                ✨ MERGE ★{inspectedTower.star + 1} (+{inspectedTower.star === 1 ? "8G" : "20G"})
              </button>
            )}
            <button
              type="button"
              className="btn btn-red"
              onClick={() => {
                onSellTower(inspectedTower.uid);
                setInspectTowerUid(null);
              }}
            >
              🔥 Bán 50% (+{getTowerSellValue(inspectedTower)}G)
            </button>
          </div>
        </div>
      )}
    </div>
  );
};

function drawBattlefield(
  ctx: CanvasRenderingContext2D,
  sim: TDSimulation,
  images: Record<string, HTMLImageElement>,
  timeSec: number,
  slowMo: boolean,
  paused: boolean,
  showEmptyPlotHighlight: boolean,
): void {
  ctx.imageSmoothingEnabled = false;

  const plateImg = images["env/aethel_battlefield_plate"];
  if (plateImg?.complete) {
    ctx.drawImage(plateImg, 0, 0, MAP_WIDTH, MAP_HEIGHT);
    // Subtle animated river shimmer over the painted river
    ctx.fillStyle = "rgba(186, 230, 253, 0.7)";
    for (let ry = 42; ry < 425; ry += 42) {
      if (ry > 186 && ry < 258) continue;
      ctx.fillRect(Math.round(552 + Math.sin(timeSec * 2 + ry) * 8), ry, 12, 2);
    }
  } else {
    // Grass & border cliffs fallback
    ctx.fillStyle = "#2b6333";
    ctx.fillRect(0, 0, MAP_WIDTH, MAP_HEIGHT);
    ctx.fillStyle = "#35783f";
    ctx.fillRect(14, 24, MAP_WIDTH - 28, MAP_HEIGHT - 40);

    ctx.fillStyle = "#4b5563";
    ctx.fillRect(0, 0, MAP_WIDTH, 32);
    ctx.fillStyle = "#64748b";
    ctx.fillRect(0, 0, MAP_WIDTH, 18);

    ctx.fillStyle = "#0369a1";
    ctx.fillRect(532, 20, 64, MAP_HEIGHT - 20);
    ctx.fillStyle = "#0ea5e9";
    ctx.fillRect(541, 20, 46, MAP_HEIGHT - 20);
    ctx.fillStyle = "#bae6fd";
    for (let ry = 36; ry < 430; ry += 38) {
      ctx.fillRect(Math.round(548 + Math.sin(timeSec * 2 + ry) * 6), ry, 16, 3);
    }

    ctx.lineCap = "round";
    ctx.lineJoin = "round";
    ctx.strokeStyle = "#8c6d46";
    ctx.lineWidth = 48;
    ctx.beginPath();
    PATH_WAYPOINTS.forEach((p, i) => (i === 0 ? ctx.moveTo(p.x, p.y) : ctx.lineTo(p.x, p.y)));
    ctx.stroke();

    ctx.strokeStyle = "#caa978";
    ctx.lineWidth = 36;
    ctx.beginPath();
    PATH_WAYPOINTS.forEach((p, i) => (i === 0 ? ctx.moveTo(p.x, p.y) : ctx.lineTo(p.x, p.y)));
    ctx.stroke();

    ctx.fillStyle = "#64748b";
    ctx.fillRect(520, 192, 88, 60);
    ctx.fillStyle = "#cbd5e1";
    ctx.fillRect(520, 192, 88, 7);
    ctx.fillRect(520, 245, 88, 7);
    ctx.fillStyle = "#94a3b8";
    ctx.fillRect(524, 200, 80, 44);
  }

  // Portal (left) & Citadel Gate (right)
  const portalImg = images["env/aethel_portal"];
  if (portalImg?.complete) {
    ctx.drawImage(portalImg, 16, 56, 68, 68);
  } else {
    ctx.fillStyle = "#7c3aed";
    ctx.fillRect(26, 66, 46, 72);
  }

  const citadelImg = images["env/aethel_citadel_gate"];
  if (citadelImg?.complete) {
    ctx.drawImage(citadelImg, 730, 152, 102, 102);
  } else {
    ctx.fillStyle = "#475569";
    ctx.fillRect(742, 140, 96, 150);
  }

  // Fire Zones
  for (const z of sim.fireZones) {
    ctx.fillStyle = "rgba(249, 115, 22, 0.28)";
    ctx.beginPath();
    ctx.arc(z.x, z.y, z.radius, 0, Math.PI * 2);
    ctx.fill();
  }

  // Build Plots + Placed Towers
  for (const plot of BUILD_PLOTS) {
    const tower = sim.towers.find((t) => t.plotId === plot.id);
    if (!tower) {
      ctx.fillStyle = showEmptyPlotHighlight ? "rgba(253, 224, 71, 0.28)" : "rgba(38, 28, 20, 0.28)";
      ctx.strokeStyle = showEmptyPlotHighlight ? "#fde047" : "#d4a448";
      ctx.lineWidth = showEmptyPlotHighlight ? 2 : 1.25;
      ctx.beginPath();
      ctx.ellipse(plot.x, plot.y + 2, 19, 10, 0, 0, Math.PI * 2);
      ctx.fill();
      ctx.stroke();
      continue;
    }

    const def = TOWERS[tower.towerId];
    const img = images[def.assetKey];
    const recoilY = Math.round(tower.recoil * 3);

    // Base plinth
    ctx.fillStyle = "#4e4131";
    ctx.beginPath();
    ctx.ellipse(plot.x, plot.y + 12, 22, 11, 0, 0, Math.PI * 2);
    ctx.fill();

    if (img?.complete) {
      ctx.drawImage(img, Math.round(plot.x - 28), Math.round(plot.y - 42 + recoilY), 56, 56);
    } else {
      ctx.fillStyle = "#64748b";
      ctx.fillRect(plot.x - 16, plot.y - 32 + recoilY, 32, 36);
    }

    if (tower.frozenTimer > 0) {
      ctx.strokeStyle = "#f97316";
      ctx.lineWidth = 3;
      ctx.strokeRect(plot.x - 26, plot.y - 40, 52, 52);
    }

    // Star rating
    ctx.fillStyle = "#fde047";
    ctx.font = "bold 11px monospace";
    ctx.textAlign = "center";
    ctx.fillText("★".repeat(tower.star), plot.x, plot.y + 26);

    // Socketed Gem pixel sprites on top of tower
    tower.gems.forEach((gem, gi) => {
      const gemImg = images[ELEMENTS[gem].assetKey];
      const gx = Math.round(plot.x - 14 + gi * 15);
      const gy = Math.round(plot.y - 54);
      if (gemImg?.complete) {
        ctx.drawImage(gemImg, gx, gy, 14, 14);
      } else {
        ctx.fillStyle = ELEMENTS[gem].color;
        ctx.strokeStyle = "#141013";
        ctx.lineWidth = 1.5;
        ctx.beginPath();
        ctx.arc(gx + 7, gy + 7, 5, 0, Math.PI * 2);
        ctx.fill();
        ctx.stroke();
      }
    });
  }

  // Barracks / Paladin Soldiers
  const soldierImg = images["heroes/aethel_soldier"];
  for (const s of sim.soldiers) {
    if (s.respawnTimer > 0) continue;
    if (soldierImg?.complete) {
      ctx.drawImage(soldierImg, Math.round(s.x - 14), Math.round(s.y - 22), 28, 28);
    } else {
      ctx.fillStyle = "#94a3b8";
      ctx.fillRect(s.x - 6, s.y - 12, 12, 14);
    }
    ctx.fillStyle = "#22c55e";
    ctx.fillRect(s.x - 10, s.y - 26, Math.round(20 * (s.hp / s.maxHp)), 3);
  }

  // Heroes
  for (const h of sim.heroes) {
    const def = HEROES[h.heroId];
    const img = images[def.assetKey];
    if (h.invulnTimer > 0) {
      ctx.strokeStyle = "rgba(96, 165, 250, 0.85)";
      ctx.lineWidth = 3;
      ctx.beginPath();
      ctx.arc(h.x, h.y - 6, 22, 0, Math.PI * 2);
      ctx.stroke();
    }
    ctx.save();
    if (h.downedTimer > 0) ctx.globalAlpha = 0.4;
    if (img?.complete) {
      ctx.drawImage(img, Math.round(h.x - 18), Math.round(h.y - 28), 36, 36);
    } else {
      ctx.fillStyle = "#38bdf8";
      ctx.fillRect(h.x - 9, h.y - 18, 18, 22);
    }
    ctx.restore();

    if (h.downedTimer > 0) {
      ctx.fillStyle = "#fca5a5";
      ctx.font = "bold 10px monospace";
      ctx.textAlign = "center";
      ctx.fillText(`⏳${Math.ceil(h.downedTimer)}s`, h.x, h.y - 30);
    } else {
      ctx.fillStyle = "#111827";
      ctx.fillRect(h.x - 14, h.y - 33, 28, 4);
      ctx.fillStyle = "#22c55e";
      ctx.fillRect(h.x - 14, h.y - 33, Math.round(28 * (h.hp / h.maxHp)), 4);
    }
  }

  // Enemies
  for (const foe of sim.enemies) {
    const def = ENEMIES[foe.enemyId];
    const img = images[def.assetKey];
    const size = foe.isBoss ? 68 : foe.enemyId === "battering_ram" ? 44 : 32;
    const bob = foe.freezeTimer > 0 ? 0 : Math.sin(timeSec * 8 + foe.pathT * 30) * 2;
    const yOff = foe.flying ? -14 : 0;

    if (foe.flying) {
      ctx.fillStyle = "rgba(0,0,0,0.28)";
      ctx.beginPath();
      ctx.ellipse(foe.x, foe.y + 4, 12, 5, 0, 0, Math.PI * 2);
      ctx.fill();
    }

    if (img?.complete) {
      ctx.drawImage(img, Math.round(foe.x - size / 2), Math.round(foe.y - size + 6 + bob + yOff), size, size);
    } else {
      ctx.fillStyle = foe.isBoss ? "#dc2626" : "#4ade80";
      ctx.fillRect(foe.x - size / 2, foe.y - size + bob, size, size);
    }

    if (foe.freezeTimer > 0) {
      ctx.strokeStyle = "#7dd3fc";
      ctx.lineWidth = 2;
      ctx.strokeRect(foe.x - size / 2, foe.y - size + 6 + yOff, size, size);
    }

    const barW = foe.isBoss ? 44 : 22;
    const barY = foe.y - size + yOff;
    ctx.fillStyle = "#111827";
    ctx.fillRect(foe.x - barW / 2, barY, barW, 4);
    ctx.fillStyle = foe.isBoss ? "#f59e0b" : "#ef4444";
    ctx.fillRect(foe.x - barW / 2, barY, Math.max(1, Math.round(barW * (foe.hp / foe.maxHp))), 4);
  }

  // Projectiles
  for (const p of sim.projectiles) {
    const px = p.x + (p.tx - p.x) * p.progress;
    const py = p.y + (p.ty - p.y) * p.progress;
    ctx.fillStyle = p.color;
    const r = p.kind === "stone" ? 5 : 4;
    ctx.fillRect(Math.round(px - r), Math.round(py - r), r * 2, r * 2);
  }

  // Chain Lightning arcs
  for (const arc of sim.chainArcs) {
    ctx.strokeStyle = arc.color;
    ctx.lineWidth = 2.5;
    ctx.beginPath();
    arc.points.forEach((pt, idx) => (idx === 0 ? ctx.moveTo(pt.x, pt.y) : ctx.lineTo(pt.x, pt.y)));
    ctx.stroke();
  }

  // Floating damage/gold texts
  for (const ft of sim.floatingTexts) {
    ctx.fillStyle = ft.color;
    ctx.font = "bold 12px monospace";
    ctx.textAlign = "center";
    ctx.fillText(ft.text, ft.x, ft.y);
  }

  // Subtle Slow-mo frame border when 5x5 is open mid-wave
  if (slowMo && !paused) {
    ctx.strokeStyle = "rgba(56, 189, 248, 0.45)";
    ctx.lineWidth = 6;
    ctx.strokeRect(3, 3, MAP_WIDTH - 6, MAP_HEIGHT - 6);
  }
}
