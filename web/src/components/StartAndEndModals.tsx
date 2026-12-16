import React from "react";
import { FACTIONS } from "../data/factions/fantasy_aethel";
import { FactionId } from "../data/types";

interface StartScreenProps {
  onStartRun: (factionId: FactionId) => void;
}

export const StartScreen: React.FC<StartScreenProps> = ({ onStartRun }) => {
  const factionList = Object.values(FACTIONS);

  return (
    <div className="modal-backdrop">
      <div className="modal-box">
        <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: 12 }}>
          <div>
            <h1 style={{ margin: 0, fontSize: 22, color: "#f8d878" }}>
              👑 SPIN OF THE CITY LORD
            </h1>
            <div style={{ fontSize: 13, color: "#cbd5e1", marginTop: 4 }}>
              Thủ Thành Real-Time (Path TD) × Máy Quay 5×5 (Adjacent Synergy) × Merge ★1→★3 × Luật Thuế &amp; Nợ 3 Kỳ
            </div>
          </div>
          <span className="pill pill-gold">WEB MVP · STYLE 1</span>
        </div>

        <div style={{ display: "grid", gridTemplateColumns: "repeat(auto-fit, minmax(250px, 1fr))", gap: 12, marginBottom: 16 }}>
          {factionList.map((f) => (
            <div
              key={f.id}
              style={{
                borderRadius: 10,
                border: f.playable ? "2px solid #f59e0b" : "1px solid #3a4258",
                background: f.playable ? "#261f1a" : "#14161f",
                padding: 14,
                opacity: f.playable ? 1 : 0.72,
                display: "flex",
                flexDirection: "column",
                justifyContent: "space-between",
                gap: 10,
              }}
            >
              <div>
                <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
                  <strong style={{ fontSize: 15, color: "#fde68a" }}>{f.name}</strong>
                  <span className="pill">{f.playable ? "FULL MVP" : "BLUEPRINT"}</span>
                </div>
                <div style={{ fontSize: 12, color: "#94a3b8", marginTop: 4 }}>{f.subtitle}</div>
                <div style={{ fontSize: 12, marginTop: 10, color: "#e2e8f0" }}>
                  <strong>Tài nguyên:</strong> {f.resources.wood.icon} {f.resources.wood.label} ·{" "}
                  {f.resources.stone.icon} {f.resources.stone.label} · {f.resources.mana.icon}{" "}
                  {f.resources.mana.label}
                </div>
                <div style={{ fontSize: 12, marginTop: 6, color: "#86efac" }}>
                  <strong>{f.passiveName}:</strong> {f.passiveDesc}
                </div>
              </div>
              <button
                type="button"
                className={f.playable ? "btn btn-amber" : "btn"}
                disabled={!f.playable}
                style={{ width: "100%", padding: "9px 12px", fontSize: 13 }}
                onClick={() => onStartRun(f.id)}
              >
                {f.playable ? "▶ CHƠI NGAY (KỲ 1 → KỲ 6)" : "ĐANG PHÁT TRIỂN (ĐỢT 3)"}
              </button>
            </div>
          ))}
        </div>

        <div className="parchment-card" style={{ fontSize: 11 }}>
          <strong>Mẹo cho Thành Chủ mới:</strong> Kéo cần gạt 5×5 để kiếm Gỗ/Đá/Mana + Bản vẽ Hỏa Long; click ô đất tròn bên bản đồ để xây Trụ; mở 5×5 giữa Wave sẽ tự <strong>Slow-mo 0.25×</strong> để cứu nguy kịp lúc; nhớ hoàn thành đủ <strong>Spin Quota</strong> và giữ Vàng đóng <strong>Thuế</strong>!
        </div>
      </div>
    </div>
  );
};

interface EndModalProps {
  outcome: "VICTORY" | "GAME_OVER";
  reason: string;
  stage: number;
  gold: number;
  onRestart: () => void;
}

export const EndModal: React.FC<EndModalProps> = ({ outcome, reason, stage, gold, onRestart }) => {
  const win = outcome === "VICTORY";
  return (
    <div className="modal-backdrop">
      <div className="modal-box" style={{ maxWidth: 480, textAlign: "center" }}>
        <div style={{ fontSize: 40 }}>{win ? "🏆" : "💀"}</div>
        <h2 style={{ margin: "8px 0", color: win ? "#fde047" : "#f87171" }}>
          {win ? "THÀNH CHỦ BẤT BẠI!" : "BỊ TRUẤT NGÔI!"}
        </h2>
        <p style={{ fontSize: 13, color: "#e2e8f0", marginBottom: 14 }}>{reason}</p>
        <div className="pill" style={{ display: "inline-block", marginBottom: 16 }}>
          Đạt tới Kỳ {stage}/6 · Quỹ còn lại {gold}G
        </div>
        <div>
          <button type="button" className="btn btn-amber" style={{ padding: "10px 22px", fontSize: 13 }} onClick={onRestart}>
            🔄 CHƠI LẠI TỪ KỲ 1
          </button>
        </div>
      </div>
    </div>
  );
};
