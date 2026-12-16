import React from "react";
import { BASIC_TOWER_IDS, HEROES, TOWERS } from "../data/factions/fantasy_aethel";
import { ELEMENTS } from "../data/shared/elements";
import { BenchCard, GamePhase, GemElement, PlacedHero, StageDef, TowerId } from "../data/types";

export type BottomTabId = "bench" | "build" | "gems" | "hero";

interface BottomDockProps {
  bottomTab: BottomTabId;
  onChangeTab: (tab: BottomTabId) => void;
  phase: GamePhase;
  stage: StageDef;
  bench: BenchCard[];
  gemBag: GemElement[];
  heroes: PlacedHero[];
  maxHeroes: number;
  wood: number;
  stone: number;
  mana: number;
  selectedBenchUid: string | null;
  selectedBuildTower: TowerId | null;
  selectedGemIndex: number | null;
  selectedHeroUid: string | null;
  onSelectBenchCard: (uid: string | null) => void;
  onMergeBenchPair: (uidA: string, uidB: string) => void;
  onSelectBuildTower: (id: TowerId | null) => void;
  onSelectGemIndex: (idx: number | null) => void;
  onSelectHeroUid: (uid: string | null) => void;
  onStartWave: () => void;
}

function getCardKey(c: BenchCard): string {
  return c.kind === "TOWER" ? `T:${c.towerId}:${c.star}` : `H:${c.heroId}:${c.star}`;
}

export const BottomDock: React.FC<BottomDockProps> = ({
  bottomTab,
  onChangeTab,
  phase,
  stage,
  bench,
  gemBag,
  heroes,
  maxHeroes,
  wood,
  stone,
  mana,
  selectedBenchUid,
  selectedBuildTower,
  selectedGemIndex,
  selectedHeroUid,
  onSelectBenchCard,
  onMergeBenchPair,
  onSelectBuildTower,
  onSelectGemIndex,
  onSelectHeroUid,
  onStartWave,
}) => {
  // Detect mergeable pairs on Bench
  const counts = new Map<string, string[]>();
  for (const card of bench) {
    if (card.star >= 3) continue;
    const key = getCardKey(card);
    counts.set(key, [...(counts.get(key) ?? []), card.uid]);
  }
  const mergePair = Array.from(counts.values()).find((uids) => uids.length >= 2) ?? null;

  const tabs: { id: BottomTabId; icon: string; label: string; badge?: string; badgeColor?: string }[] = [
    {
      id: "bench",
      icon: "📦",
      label: `Bench (${bench.length}/8)`,
      badge: mergePair ? "MERGE!" : undefined,
      badgeColor: "#16a34a",
    },
    { id: "build", icon: "🏗️", label: "Xây Trụ Cơ Bản" },
    {
      id: "gems",
      icon: "💎",
      label: "Ngọc Thuộc Tính",
      badge: gemBag.length > 0 ? String(gemBag.length) : undefined,
      badgeColor: "#2563eb",
    },
    { id: "hero", icon: "🛡️", label: `Hero (${heroes.length}/${maxHeroes})` },
  ];

  const canCallWave = phase === "PREP";

  return (
    <div className="bottom-dock">
      <div className="bottom-bar-row">
        <div className="bottom-tabs">
          {tabs.map((t) => (
            <button
              key={t.id}
              type="button"
              className={`bt-btn ${bottomTab === t.id ? "active" : ""}`}
              onClick={() => onChangeTab(t.id)}
            >
              <span>{t.icon}</span>
              <span>{t.label}</span>
              {t.badge && (
                <span
                  style={{
                    padding: "1px 5px",
                    borderRadius: 4,
                    fontSize: 9,
                    fontWeight: 800,
                    background: t.badgeColor,
                    color: "#fff",
                  }}
                >
                  {t.badge}
                </span>
              )}
            </button>
          ))}
        </div>

        <button type="button" className="wave-btn" disabled={!canCallWave} onClick={onStartWave}>
          {phase === "WAVE" ? `⚔️ ĐANG WAVE ${stage.stage}` : `▶ GỌI WAVE ${stage.stage}`}
        </button>
      </div>

      <div className="bottom-tray">
        {bottomTab === "bench" && (
          <div style={{ display: "flex", flexDirection: "column", gap: 6 }}>
            <div className="bench-grid">
              {Array.from({ length: 8 }, (_, i) => {
                const card = bench[i];
                if (!card) {
                  return (
                    <div key={i} className="bench-slot">
                      Trống
                    </div>
                  );
                }
                const key = getCardKey(card);
                const isMergeable = card.star < 3 && (counts.get(key)?.length ?? 0) >= 2;
                const isSelected = selectedBenchUid === card.uid;
                const asset =
                  card.kind === "TOWER"
                    ? `/assets/${TOWERS[card.towerId].assetKey}.png`
                    : `/assets/${HEROES[card.heroId].assetKey}.png`;
                const title =
                  card.kind === "TOWER"
                    ? TOWERS[card.towerId].name
                    : HEROES[card.heroId].name;

                return (
                  <button
                    key={card.uid}
                    type="button"
                    className={`bench-card ${isSelected ? "selected" : ""} ${isMergeable ? "mergeable" : ""}`}
                    title={`${title} ★${card.star} — Click để chọn đặt lên bản đồ hoặc Merge!`}
                    onClick={() => {
                      if (isSelected) {
                        onSelectBenchCard(null);
                        return;
                      }
                      const sel = bench.find((b) => b.uid === selectedBenchUid);
                      if (sel && sel.uid !== card.uid && getCardKey(sel) === key && sel.star < 3) {
                        onMergeBenchPair(sel.uid, card.uid);
                        return;
                      }
                      onSelectBenchCard(card.uid);
                    }}
                  >
                    <img className="pixel" src={asset} width={28} height={28} alt={title} />
                    <span style={{ fontSize: 9, fontWeight: 700, color: "#fde68a", lineHeight: 1 }}>
                      {"★".repeat(card.star)}
                    </span>
                  </button>
                );
              })}
            </div>
            <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", fontSize: 11, color: "#cbd5e1" }}>
              <span>
                {selectedBenchUid
                  ? "👉 Click ô đất trống (hoặc bản sao cùng cấp để Merge ★)!"
                  : "Chọn thẻ ở Bench để đặt lên ô đất (Trụ) / ra đường (Hero) hoặc ghép 2 thẻ giống nhau."}
              </span>
              {mergePair && (
                <button
                  type="button"
                  className="btn btn-green"
                  onClick={() => onMergeBenchPair(mergePair[0], mergePair[1])}
                >
                  ✨ MERGE NHANH (+{bench.find((b) => b.uid === mergePair[0])?.star === 1 ? "8G ★2" : "20G ★3"})
                </button>
              )}
            </div>
          </div>
        )}

        {bottomTab === "build" && (
          <div style={{ display: "grid", gridTemplateColumns: "repeat(4, minmax(0, 1fr))", gap: 6 }}>
            {BASIC_TOWER_IDS.map((tid) => {
              const t = TOWERS[tid];
              const cost = t.buildCost ?? {};
              const afford =
                wood >= (cost.wood ?? 0) &&
                stone >= (cost.stone ?? 0) &&
                mana >= (cost.mana ?? 0);
              const selected = selectedBuildTower === tid;
              return (
                <button
                  key={tid}
                  type="button"
                  disabled={!afford}
                  onClick={() => onSelectBuildTower(selected ? null : tid)}
                  style={{
                    padding: 6,
                    borderRadius: 7,
                    border: selected ? "2px solid #fde047" : "1px solid #a88246",
                    background: selected ? "#3d2f22" : "#2a232e",
                    color: "#f4ede2",
                    display: "flex",
                    alignItems: "center",
                    gap: 6,
                    cursor: afford ? "pointer" : "not-allowed",
                    opacity: afford ? 1 : 0.5,
                    textAlign: "left",
                  }}
                >
                  <img className="pixel" src={`/assets/${t.assetKey}.png`} width={32} height={32} alt={t.name} />
                  <div>
                    <div style={{ fontSize: 11, fontWeight: 700 }}>{t.name}</div>
                    <div style={{ fontSize: 10, color: "#fde68a", display: "flex", alignItems: "center", gap: 5 }}>
                      {cost.wood ? (
                        <span style={{ display: "inline-flex", alignItems: "center", gap: 2 }}>
                          {cost.wood}
                          <img className="pixel" src="/assets/symbols/sym_forest.png" width={12} height={12} alt="Gỗ" />
                        </span>
                      ) : null}
                      {cost.stone ? (
                        <span style={{ display: "inline-flex", alignItems: "center", gap: 2 }}>
                          {cost.stone}
                          <img className="pixel" src="/assets/symbols/sym_quarry.png" width={12} height={12} alt="Đá" />
                        </span>
                      ) : null}
                      {cost.mana ? (
                        <span style={{ display: "inline-flex", alignItems: "center", gap: 2 }}>
                          {cost.mana}
                          <img className="pixel" src="/assets/symbols/sym_mana.png" width={12} height={12} alt="Mana" />
                        </span>
                      ) : null}
                    </div>
                  </div>
                </button>
              );
            })}
          </div>
        )}

        {bottomTab === "gems" && (
          <div style={{ display: "flex", flexWrap: "wrap", gap: 6, alignItems: "center" }}>
            {gemBag.length === 0 ? (
              <span style={{ fontSize: 12, color: "#94a3b8" }}>
                Chưa có Ngọc dự trữ. Mua thêm ở Tab 💰 SHOP sau mỗi kỳ Thuế!
              </span>
            ) : (
              gemBag.map((g, idx) => {
                const el = ELEMENTS[g];
                const selected = selectedGemIndex === idx;
                return (
                  <button
                    key={`${g}_${idx}`}
                    type="button"
                    onClick={() => onSelectGemIndex(selected ? null : idx)}
                    style={{
                      padding: "5px 10px",
                      borderRadius: 7,
                      border: selected ? "2px solid #fde047" : `1px solid ${el.color}`,
                      background: selected ? "#263344" : "#1c1f2b",
                      color: "#f1f5f9",
                      display: "flex",
                      alignItems: "center",
                      gap: 6,
                      cursor: "pointer",
                      fontSize: 11,
                    }}
                    title={el.shortDesc}
                  >
                    <img className="pixel" src={`/assets/${el.assetKey}.png`} width={24} height={24} alt={el.name} />
                    <span>{el.name}</span>
                  </button>
                );
              })
            )}
            {selectedGemIndex !== null && (
              <span style={{ fontSize: 11, color: "#7dd3fc" }}>
                👉 Click Trụ trên bản đồ để khảm Ngọc (★2+ khảm 2 Ngọc khác loại nổ Phản Ứng!)
              </span>
            )}
          </div>
        )}

        {bottomTab === "hero" && (
          <div style={{ display: "flex", flexWrap: "wrap", gap: 8, alignItems: "center" }}>
            {heroes.map((h) => {
              const def = HEROES[h.heroId];
              const selected = selectedHeroUid === h.uid;
              return (
                <button
                  key={h.uid}
                  type="button"
                  onClick={() => onSelectHeroUid(selected ? null : h.uid)}
                  style={{
                    padding: "5px 10px",
                    borderRadius: 7,
                    border: selected ? "2px solid #fde047" : "1px solid #60a5fa",
                    background: selected ? "#1e3a5f" : "#1b2234",
                    color: "#f1f5f9",
                    display: "flex",
                    alignItems: "center",
                    gap: 8,
                    cursor: "pointer",
                    fontSize: 11,
                  }}
                >
                  <img className="pixel" src={`/assets/${def.assetKey}.png`} width={26} height={26} alt={def.name} />
                  <div style={{ textAlign: "left" }}>
                    <div style={{ fontWeight: 700 }}>
                      {def.name} {"★".repeat(h.star)}
                    </div>
                    <div style={{ fontSize: 10, color: h.downedTimer > 0 ? "#f87171" : "#86efac" }}>
                      {h.downedTimer > 0
                        ? `Ngất · hồi sau ${Math.ceil(h.downedTimer)}s`
                        : `HP ${Math.round(h.hp)}/${h.maxHp}`}
                    </div>
                  </div>
                </button>
              );
            })}
            <span style={{ fontSize: 11, color: "#cbd5e1" }}>
              {selectedHeroUid
                ? "👉 Click lên đường mòn bản đồ để điều Hero tới vị trí mới!"
                : "Chọn Hero để điều vị trí chặn quái trên đường."}
            </span>
          </div>
        )}
      </div>
    </div>
  );
};
