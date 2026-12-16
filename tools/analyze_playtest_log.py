#!/usr/bin/env python3
"""Analyze Spin of the City Lord playtest JSONL telemetry for game balance tuning.

Usage:
    python tools/analyze_playtest_log.py                 # uses godot/logs/latest_path.txt or newest .jsonl
    python tools/analyze_playtest_log.py --list          # list all playtest logs newest-first
    python tools/analyze_playtest_log.py path/to/log.jsonl
"""

from __future__ import annotations

import json
import sys
from collections import Counter, defaultdict
from pathlib import Path


def get_logs_dir() -> Path:
    return Path(__file__).resolve().parent.parent / "godot" / "logs"


def resolve_log_path(argv: list[str]) -> Path:
    if len(argv) >= 2 and argv[1].strip():
        return Path(argv[1]).expanduser().resolve()
    logs_dir = get_logs_dir()
    latest_ptr = logs_dir / "latest_path.txt"
    if latest_ptr.exists():
        cand = Path(latest_ptr.read_text(encoding="utf-8").strip())
        if cand.exists():
            return cand
    candidates = sorted(logs_dir.glob("playtest_*.jsonl"), key=lambda p: p.stat().st_mtime, reverse=True)
    if candidates:
        return candidates[0]
    raise FileNotFoundError(f"No playtest .jsonl log found in {logs_dir}")


def list_playtest_logs() -> int:
    logs_dir = get_logs_dir()
    candidates = sorted(logs_dir.glob("playtest_*.jsonl"), key=lambda p: p.stat().st_mtime, reverse=True) if logs_dir.exists() else []
    print(f"# Playtest Logs (`{logs_dir}`)")
    if not candidates:
        print("No `playtest_*.jsonl` logs found yet.")
        return 0
    print("| File | Started At | Outcome | Map·Stage | Waves | Spins | Events |")
    print("| :--- | :--- | :--- | :---: | ---: | ---: | ---: |")
    for p in candidates:
        events = load_events(p)
        rs = next((e for e in events if e.get("ev") == "run_start"), None)
        re_ev = next((e for e in reversed(events) if e.get("ev") == "run_end"), None)
        started_at = (rs.get("data", {}).get("started_at") if rs else None) or (events[0].get("at") if events else "?")
        outcome = re_ev.get("data", {}).get("outcome", "?") if re_ev else "(in progress)"
        last_ev = re_ev or (events[-1] if events else {})
        map_stage = f"M{last_ev.get('map', '?')}·W{last_ev.get('stage', '?')}"
        waves = re_ev.get("data", {}).get("waves_cleared") if re_ev else sum(1 for e in events if e.get("ev") == "wave_end")
        spins = re_ev.get("data", {}).get("total_spins") if re_ev else sum(1 for e in events if e.get("ev") == "spin")
        print(f"| `{p.name}` | `{started_at}` | `{outcome}` | {map_stage} | {waves} | {spins} | {len(events)} |")
    return 0


def load_events(path: Path) -> list[dict]:
    events: list[dict] = []
    with path.open("r", encoding="utf-8") as fh:
        for line_no, raw in enumerate(fh, 1):
            txt = raw.strip()
            if not txt:
                continue
            try:
                events.append(json.loads(txt))
            except json.JSONDecodeError as exc:
                print(f"[warn] skipping malformed line {line_no}: {exc}", file=sys.stderr)
    return events


def main(argv: list[str]) -> int:
    if len(argv) >= 2 and argv[1].strip() == "--list":
        return list_playtest_logs()
    try:
        log_path = resolve_log_path(argv)
    except FileNotFoundError as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1

    events = load_events(log_path)
    if not events:
        print(f"ERROR: Log file is empty: {log_path}", file=sys.stderr)
        return 1

    run_start = next((e for e in events if e.get("ev") == "run_start"), None)
    run_end = next((e for e in reversed(events) if e.get("ev") == "run_end"), None)
    spins = [e for e in events if e.get("ev") == "spin"]
    econ_actions = [e for e in events if e.get("ev") == "econ_action"]
    unit_actions = [e for e in events if e.get("ev") == "unit_action"]
    shop_events = [e for e in events if e.get("ev") == "shop"]
    tax_events = [e for e in events if e.get("ev") == "tax"]
    wave_starts = { (e.get("map"), e.get("stage")): e for e in events if e.get("ev") == "wave_start" }
    wave_ends = [e for e in events if e.get("ev") == "wave_end"]
    draft_syms = [e for e in events if e.get("ev") == "draft_symbol"]
    draft_relics = [e for e in events if e.get("ev") == "draft_relic"]
    deck_removes = [e for e in events if e.get("ev") == "deck_remove"]
    milestones = [e for e in events if e.get("ev") == "spin_milestone"]

    started_at = (run_start.get("data", {}).get("started_at") if run_start else None) or events[0].get("at")
    ended_at = events[-1].get("at")

    print(f"# Playtest Balance Report: `{log_path.name}`")
    print(f"- **Path:** `{log_path}`")
    if started_at or ended_at:
        print(f"- **Time:** `{started_at or '?'}` -> `{ended_at or '?'}` | **Events:** `{len(events)}` | **Duration:** `{events[-1].get('ts', 0)}s`")
    else:
        print(f"- **Events:** `{len(events)}` | **Duration:** `{events[-1].get('ts', 0)}s`")
    if run_start:
        rs = run_start.get("data", {})
        print(f"- **Start:** Faction `{rs.get('faction', '?')}` | Seed `{rs.get('seed', '?')}` | Initial Res: `{rs.get('res', {})}`")
    if run_end:
        re_d = run_end.get("data", {})
        print(
            f"- **Outcome:** `{re_d.get('outcome', '?')}` at Map `{run_end.get('map')}` Stage `{run_end.get('stage')}` "
            f"| Waves Cleared: `{re_d.get('waves_cleared', len(wave_ends))}` | Spins: `{re_d.get('total_spins', len(spins))}`"
        )
        print(f"- **End Snapshot:** `{re_d.get('res', {})}` | Relics (`{len(re_d.get('items', []))}`): `{re_d.get('items', [])}`")
    else:
        last_ev = events[-1]
        print(f"- **Outcome:** `(in progress / unclosed)` — Last Event `{last_ev.get('ev')}` at Map `{last_ev.get('map')}` Stage `{last_ev.get('stage')}`")

    # 1. Economy Summary
    print("\n## 1. Economy & Gamble Telemetry")
    spin_cost_total = sum(int(e["data"].get("cost", 0)) for e in spins)
    spin_inwave_cnt = sum(1 for e in spins if e["data"].get("in_wave"))
    spin_g = sum(int(e["data"].get("yield", {}).get("g", 0)) for e in spins)
    spin_w = sum(int(e["data"].get("yield", {}).get("w", 0)) for e in spins)
    spin_s = sum(int(e["data"].get("yield", {}).get("s", 0)) for e in spins)
    spin_m = sum(int(e["data"].get("yield", {}).get("m", 0)) for e in spins)
    tier_counts = Counter(e["data"].get("tier", "NORMAL") for e in spins)

    combat_g = sum(int(w["data"].get("combat_gold", 0)) for w in wave_ends)
    clear_g = sum(int(w["data"].get("clear_gold", 0)) for w in wave_ends)
    merge_g = sum(int(u["data"].get("bonus_g", 0)) for u in unit_actions)
    sell_g = sum(int(a["data"].get("gain_g", 0)) for a in econ_actions)

    spend_by_action: Counter[str] = Counter()
    wood_spend = 0
    stone_spend = 0
    mana_spend = 0
    auto_repair_g = 0
    for a in econ_actions:
        ad = a["data"]
        act = str(ad.get("action", "other"))
        spend_by_action[act] += int(ad.get("g", 0))
        wood_spend += int(ad.get("w", 0))
        stone_spend += int(ad.get("s", 0))
        mana_spend += int(ad.get("m", 0))
        if ad.get("auto"):
            auto_repair_g += int(ad.get("g", 0))

    shop_g = sum(int(s["data"].get("g", 0)) for s in shop_events)
    tax_g = sum(int(t["data"].get("gold_before", 0)) - int(t["data"].get("gold_after", 0)) for t in tax_events)

    print(f"- **Gold Income:** Spin `+{spin_g}G` | Combat Kills `+{combat_g}G` | Wave Clear `+{clear_g}G` | Merge `+{merge_g}G` | Fire-Sale `+{sell_g}G` (**Total `+{spin_g + combat_g + clear_g + merge_g + sell_g}G`**)")
    print(
        f"- **Gold Spend:** Spins `-{spin_cost_total}G` | Build/Upgrade/Recruit/Repair `-{sum(spend_by_action.values())}G` (Auto-Repair `-{auto_repair_g}G`) "
        f"| Shop `-{shop_g}G` | Tax `-{tax_g}G` (**Spend Breakdown:** `{dict(spend_by_action)}`)"
    )
    print(f"- **Materials Flow:** Spin Yield `+{spin_w}W +{spin_s}S +{spin_m}M` | Build/Repair Spend `-{wood_spend}W -{stone_spend}S -{mana_spend}M`")
    if spins:
        n = len(spins)
        print(
            f"- **Gamble Averages (`{n}` spins, `{spin_inwave_cnt}` mid-wave):** "
            f"`{spin_g / n:.2f}G`, `{spin_w / n:.2f}W`, `{spin_s / n:.2f}S`, `{spin_m / n:.2f}M` per spin | Tiers: `{dict(tier_counts)}`"
        )
    if draft_syms or draft_relics or deck_removes:
        pick_s = sum(1 for d in draft_syms if d["data"].get("action") == "pick")
        skip_s = sum(1 for d in draft_syms if d["data"].get("action") == "skip")
        print(f"- **Deck Drafts:** Picked `{pick_s}` Symbols / Skipped `{skip_s}` / Removed `{len(deck_removes)}` | Relic Picks `{sum(1 for d in draft_relics if d['data'].get('action') == 'pick')}`")
    if milestones:
        ms_relic = sum(1 for m in milestones if m["data"].get("relic_hit"))
        ms_loot = sum(1 for m in milestones if m["data"].get("loot") and not m["data"].get("consolation"))
        ms_cons = sum(1 for m in milestones if m["data"].get("consolation"))
        ms_spins = [int(m["data"].get("spin_no", 0)) for m in milestones]
        print(f"- **Spin Milestones (`{ms_spins}`):** Relic Drafts `{ms_relic}` | Loot Drops `{ms_loot}` | Consolations `{ms_cons}`")
    if tax_events:
        print(f"- **Tax History:** `{[ {'cycle': t.get('cycle'), **t.get('data', {})} for t in tax_events ]}`")

    # 2. Combat Damage, DPS & Mechanics
    print("\n## 2. Combat Damage, DPS & Mechanics Breakdown")
    total_dur = sum(float(w["data"].get("duration_s", 0.0)) for w in wave_ends)
    dmg_src: defaultdict[str, float] = defaultdict(float)
    dmg_elem: defaultdict[str, float] = defaultdict(float)
    reactions: Counter[str] = Counter()
    skills: Counter[str] = Counter()
    total_kb = 0
    total_nets = 0
    total_heal = 0.0
    total_heal_casts = 0
    total_spawned: Counter[str] = Counter()
    total_killed: Counter[str] = Counter()
    total_leaked: Counter[str] = Counter()

    for w in wave_ends:
        wd = w["data"]
        for k, v in wd.get("damage_by_source", {}).items():
            dmg_src[k] += float(v)
        for k, v in wd.get("damage_by_element", {}).items():
            dmg_elem[k] += float(v)
        for k, v in wd.get("reactions_triggered", {}).items():
            reactions[k] += int(v)
        for k, v in wd.get("skills_cast", {}).items():
            skills[k] += int(v)
        total_kb += int(wd.get("knockbacks", 0))
        total_nets += int(wd.get("air_nets", 0))
        total_heal += float(wd.get("healer_healed", 0.0))
        total_heal_casts += int(wd.get("healer_casts", 0))
        for k, v in wd.get("enemies_spawned", {}).items():
            total_spawned[k] += int(v)
        for k, v in wd.get("enemies_killed", {}).items():
            total_killed[k] += int(v)
        for k, v in wd.get("enemies_leaked", {}).items():
            total_leaked[k] += int(v)

    grand_dmg = sum(dmg_src.values())
    if dmg_src:
        print("| Source | Total Damage | Share | Avg DPS (across active combat) |")
        print("| :--- | ---: | ---: | ---: |")
        for src, val in sorted(dmg_src.items(), key=lambda kv: kv[1], reverse=True):
            share = (val / grand_dmg * 100.0) if grand_dmg > 0 else 0.0
            dps = (val / total_dur) if total_dur > 0 else 0.0
            print(f"| `{src}` | {val:.1f} | {share:.1f}% | {dps:.1f} |")
    else:
        print("- *(No completed wave damage recorded yet)*")

    print(f"- **Elements:** `{ {k: round(v, 1) for k, v in sorted(dmg_elem.items(), key=lambda kv: kv[1], reverse=True)} }`")
    print(f"- **Mechanics:** Reactions `{dict(reactions)}` | Skills `{dict(skills)}` | Knockbacks `{total_kb}` | Sky Nets `{total_nets}` | Healed `{total_heal:.1f}` ({total_heal_casts} casts)")
    print(f"- **Enemies:** Spawned `{sum(total_spawned.values())}` `{dict(total_spawned)}` | Killed `{sum(total_killed.values())}` | Leaked `{sum(total_leaked.values())}` `{dict(total_leaked)}`")

    # 3. Per-Wave Timeline
    if wave_ends:
        print("\n## 3. Per-Wave Curve & Bottlenecks")
        print("| Map·Wave | Weather / ToD | Dur | Pacing (0.25x/1x/2x) | Spawned / Leaked | HP Lost | Wall Dmg / Breaches | Combat+Clear G |")
        print("| :--- | :--- | ---: | :--- | :---: | ---: | :--- | ---: |")
        for w in wave_ends:
            wd = w["data"]
            pac = wd.get("pacing", {})
            sp_c = sum(int(v) for v in wd.get("enemies_spawned", {}).values())
            lk_c = sum(int(v) for v in wd.get("enemies_leaked", {}).values())
            wdmg = sum(float(v) for v in wd.get("wall_dmg_taken", {}).values())
            br_cnt = len(wd.get("walls_breached", []))
            g_tot = int(wd.get("combat_gold", 0)) + int(wd.get("clear_gold", 0))
            pac_s = f"{pac.get('slowmo_s', 0)}/{pac.get('x1_s', 0)}/{pac.get('x2_s', 0)}s"
            br_tag = f" ({br_cnt} BREACH!)" if br_cnt > 0 else ""
            print(
                f"| M{w.get('map')}·W{w.get('stage')} ({wd.get('result', '?')}) | {wd.get('weather', '?')} / {wd.get('time_of_day', '?')} "
                f"| {float(wd.get('duration_s', 0.0)):.1f}s | {pac_s} | {sp_c} / {lk_c} | -{int(wd.get('city_hp_lost', 0))} "
                f"| {wdmg:.0f}{br_tag} | +{g_tot}G |"
            )

    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
