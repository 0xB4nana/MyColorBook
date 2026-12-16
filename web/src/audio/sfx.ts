export type SfxId =
  | "lever_pull"
  | "reel_stop"
  | "synergy_ding"
  | "card_drop"
  | "tower_build"
  | "merge_burst"
  | "gem_socket"
  | "attack_arrow"
  | "attack_cannon"
  | "attack_magic"
  | "reaction_proc"
  | "coin_drop"
  | "hero_skill"
  | "tax_paid"
  | "debt_warn";

class ChiptuneAudio {
  private ctx: AudioContext | null = null;
  public muted = false;
  private comboStep = 0;

  private ensureCtx(): AudioContext | null {
    if (this.muted || typeof window === "undefined") return null;
    if (!this.ctx) {
      const AC = window.AudioContext || (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
      if (!AC) return null;
      this.ctx = new AC();
    }
    if (this.ctx.state === "suspended") {
      this.ctx.resume().catch(() => {});
    }
    return this.ctx;
  }

  private tone(freq: number, dur: number, type: OscillatorType, vol = 0.08, delay = 0, slideTo?: number): void {
    const ctx = this.ensureCtx();
    if (!ctx) return;
    const t0 = ctx.currentTime + delay;
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(freq, t0);
    if (slideTo) {
      osc.frequency.exponentialRampToValueAtTime(Math.max(40, slideTo), t0 + dur);
    }
    gain.gain.setValueAtTime(vol, t0);
    gain.gain.exponentialRampToValueAtTime(0.001, t0 + dur);
    osc.connect(gain);
    gain.connect(ctx.destination);
    osc.start(t0);
    osc.stop(t0 + dur + 0.01);
  }

  public resetCombo(): void {
    this.comboStep = 0;
  }

  public play(id: SfxId): void {
    switch (id) {
      case "lever_pull":
        this.tone(170, 0.09, "triangle", 0.1, 0, 90);
        this.tone(240, 0.07, "square", 0.05, 0.08, 360);
        break;
      case "reel_stop":
        for (let i = 0; i < 5; i++) {
          this.tone(320 + i * 35, 0.03, "square", 0.035, i * 0.045);
        }
        break;
      case "synergy_ding": {
        const pitch = 523 * Math.pow(1.12, Math.min(8, this.comboStep++));
        this.tone(pitch, 0.11, "square", 0.06);
        break;
      }
      case "card_drop":
        this.tone(523, 0.07, "triangle", 0.08, 0);
        this.tone(784, 0.11, "triangle", 0.08, 0.06);
        break;
      case "tower_build":
        this.tone(140, 0.08, "triangle", 0.1, 0, 85);
        this.tone(420, 0.07, "square", 0.05, 0.06);
        break;
      case "merge_burst":
        [523, 659, 784, 1046].forEach((f, i) => this.tone(f, 0.12, "square", 0.06, i * 0.055));
        break;
      case "gem_socket":
        this.tone(880, 0.08, "sine", 0.08, 0, 1320);
        this.tone(1320, 0.12, "triangle", 0.06, 0.05);
        break;
      case "attack_arrow":
        this.tone(620, 0.04, "triangle", 0.025, 0, 340);
        break;
      case "attack_cannon":
        this.tone(120, 0.12, "sawtooth", 0.05, 0, 48);
        break;
      case "attack_magic":
        this.tone(740, 0.07, "sine", 0.03, 0, 440);
        break;
      case "reaction_proc":
        this.tone(300, 0.12, "sawtooth", 0.07, 0, 920);
        break;
      case "coin_drop":
        this.tone(988, 0.05, "square", 0.04, 0);
        this.tone(1318, 0.09, "square", 0.04, 0.04);
        break;
      case "hero_skill":
        this.tone(392, 0.1, "sawtooth", 0.08, 0);
        this.tone(587, 0.16, "square", 0.08, 0.08);
        break;
      case "tax_paid":
        [440, 554, 659].forEach((f, i) => this.tone(f, 0.1, "triangle", 0.07, i * 0.06));
        break;
      case "debt_warn":
        this.tone(190, 0.18, "sawtooth", 0.09, 0, 110);
        this.tone(140, 0.24, "sawtooth", 0.09, 0.16, 95);
        break;
    }
  }
}

export const sfx = new ChiptuneAudio();
