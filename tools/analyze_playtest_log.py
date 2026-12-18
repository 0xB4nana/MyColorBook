#!/usr/bin/env python3
"""Analyze Ari & Nami: Storybook Color Defense playtest JSONL telemetry.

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

COLOR_ORDER = [
    "black",
    "white",
    "red",
    "yellow",
    "sky_blue",
    "orange",
    "green",
    "purple",
    "brown",
    "turquoise",
    "magenta",
    "prism",
]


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


def is_color_schema(events: list[dict]) -> bool:
    for e in events:
        if int(e.get("schema", 1)) >= 2:
            return True
    rs = next((e for e in events if e.get("ev") == "run_start"), None)
    return bool(rs and "pigments" in rs.get("data", {}))


def list_playtest_logs() -> int:
    logs_dir = get_logs_dir()
    candidates = sorted(logs_dir.glob("playtest_*.jsonl"), key=lambda p: p.stat().st_mtime, reverse=True) if logs_dir.exists() else []
    print(f"# Playtest Logs (`{logs_dir}`)")
    if not candidates:
        print("No `playtest_*.jsonl` logs found yet.")
        return 0
    print("| File | Started At | Outcome | Wave·Cycle | Cleared | Spins | Page Color | Events |")
    print("| :--- | :--- | :--- | :---: | ---: | ---: | ---: | ---: |")
    for p in candidates:
        events = load_events(p)
        rs = next((e for e in events if e.get("ev") == "run_start"), None)
        re_ev = next((e for e in reversed(events) if e.get("ev") == "run_end"), None)
        started_at = (rs.get("data", {}).get("started_at") if rs else None) or (events[0].get("at") if events else "?")
        outcome = re_ev.get("data", {}).get("outcome", "?") if re_ev else "(in progress)"
        last_ev = re_ev or (events[-1] if events else {})
        if is_color_schema(events):
            wave_lbl = f"W{last_ev.get('wave', last_ev.get('stage', '?'))}·C{last_ev.get('cycle', '?')}"
        else:
            wave_lbl = f"M{last_ev.get('map', '?')}·W{last_ev.get('stage', '?')}"
        waves = re_ev.get("data", {}).get("waves_cleared") if re_ev else sum(1 for e in events if e.get("ev") == "wave_end")
        spins = re_ev.get("data", {}).get("total_spins") if re_ev else sum(1 for e in events if e.get("ev") == "spin")
        pcol = "?"
        if re_ev and "page_color_pct" in re_ev.get("data", {}):
            pcol = f"{re_ev['data']['page_color_pct']}%"
        else:
            w_ends = [e for e in events if e.get("ev") == "wave_end"]
            if w_ends and "page_color_pct" in w_ends[-1].get("data", {}):
                pcol = f"{w_ends[-1]['data']['page_color_pct']}%"
        print(f"| `{p.name}` | `{started_at}` | `{outcome}` | {wave_lbl} | {waves} | {spins} | {pcol} | {len(events)} |")
    return 0


def _ordered_colors(keys) -> list[str]:
    ks = set(keys)
    ordered = [c for c in COLOR_ORDER if c in ks]
    extras = sorted(c for c in ks if c not in COLOR_ORDER)
    return ordered + extras


def _fmt_pigments(d: dict) -> str:
    if not d:
        return "{}"
    parts = [f"{k}:{int(d[k])}" for k in _ordered_colors(d.keys()) if int(d[k]) != 0]
    return ", ".join(parts) if parts else "{0}"


def analyze_color_log(log_path: Path, events: list[dict]) -> int:
    run_start = next((e for e in events if e.get("ev") == "run_start"), None)
    run_end = next((e for e in reversed(events) if e.get("ev") == "run_end"), None)
    spins = [e for e in events if e.get("ev") == "spin"]
    mixes = [e for e in events if e.get("ev") == "color_mix"]
    builds = [e for e in events if e.get("ev") == "build_action"]
    repairs = [e for e in events if e.get("ev") == "repair_wall"]
    recycles = [e for e in events if e.get("ev") == "bench_recycle"]
    research = [e for e in events if e.get("ev") == "research_unlock"]
    draft_syms = [e for e in events if e.get("ev") == "draft_symbol"]
    draft_builders = [e for e in events if e.get("ev") == "draft_builder"]
    draft_relics = [e for e in events if e.get("ev") == "draft_relic"]
    deck_removes = [e for e in events if e.get("ev") == "deck_remove"]
    tax_events = [e for e in events if e.get("ev") == "tax"]
    shop_events = [e for e in events if e.get("ev") == "shop"]
    wave_ends = [e for e in events if e.get("ev") == "wave_end"]

    started_at = (run_start.get("data", {}).get("started_at") if run_start else None) or events[0].get("at")
    ended_at = events[-1].get("at")

    print(f"# Color Gameplay Balance & Economy Report: `{log_path.name}`")
    print(f"- **Path:** `{log_path}`")
    print(f"- **Time:** `{started_at or '?'}` -> `{ended_at or '?'}` | **Events:** `{len(events)}` | **Duration:** `{events[-1].get('ts', 0)}s`")

    start_pigments: dict[str, int] = {}
    if run_start:
        rs = run_start.get("data", {})
        start_pigments = {str(k): int(v) for k, v in rs.get("pigments", {}).items()}
        print(
            f"- **Start:** Seed `{rs.get('seed', '?')}` | HP `{rs.get('city_hp', '?')}/{rs.get('max_city_hp', '?')}` "
            f"| Deck `{rs.get('deck_size', '?')}` | Pigments: `{_fmt_pigments(start_pigments)}`"
        )
    if run_end:
        rd = run_end.get("data", {})
        brd = rd.get("board", {})
        print(
            f"- **Outcome:** `{rd.get('outcome', '?')}` at Wave `{rd.get('wave', run_end.get('wave'))}` (Cycle `{rd.get('cycle', run_end.get('cycle'))}`) "
            f"| Cleared `{rd.get('waves_cleared', len(wave_ends))}` | Spins `{rd.get('total_spins', len(spins))}` "
            f"| HP `{rd.get('city_hp', '?')}/{rd.get('max_city_hp', '?')}` | Page Color `{rd.get('page_color_pct', '?')}%`"
        )
        print(
            f"- **End Snapshot:** Pigments `{_fmt_pigments(rd.get('pigments', {}))}` "
            f"| Discovered `{rd.get('discovered_colors', [])}` | Relics `{rd.get('relics', [])}` "
            f"| Deck `{rd.get('deck_size', '?')}` | Board: `{len(brd.get('towers', []))}T / {len(brd.get('barracks', []))}B`"
        )
    else:
        last_ev = events[-1]
        print(
            f"- **Outcome:** `(in progress / unclosed)` — Last Event `{last_ev.get('ev')}` "
            f"at Wave `{last_ev.get('wave', '?')}` Cycle `{last_ev.get('cycle', '?')}`"
        )

    # 1. Color Economy & Gamble Telemetry
    print("\n## 1. Color Economy & Gamble Telemetry")
    income_by_src: dict[str, Counter[str]] = defaultdict(Counter)
    spend_by_src: dict[str, Counter[str]] = defaultdict(Counter)
    income_tot: Counter[str] = Counter()
    spend_tot: Counter[str] = Counter()

    def add_in(src: str, col: str, qty: int) -> None:
        if qty > 0:
            income_by_src[src][col] += qty
            income_tot[col] += qty

    def add_out(src: str, col: str, qty: int) -> None:
        if qty > 0:
            spend_by_src[src][col] += qty
            spend_tot[col] += qty

    tier_counts: Counter[str] = Counter()
    spin_recipes = 0
    spin_builder_drafts = 0
    spin_research = 0
    for s in spins:
        sd = s.get("data", {})
        c_bw = int(sd.get("cost_bw", 0))
        add_out("spin_cost", "black", c_bw)
        add_out("spin_cost", "white", c_bw)
        for col, qty in sd.get("pigments_gained", {}).items():
            add_in("spin_yield", str(col), int(qty))
        tier_counts[str(sd.get("tier", "NORMAL"))] += 1
        spin_recipes += len(sd.get("recipes_dropped", []))
        spin_builder_drafts += int(sd.get("builder_drafts_count", 0))
        spin_research += int(sd.get("research_unlocks", 0))

    for w in wave_ends:
        wd = w.get("data", {})
        add_in("combat_drop", "black", int(wd.get("black_earned", 0)))
        add_in("combat_drop", "white", int(wd.get("white_earned", 0)))
        for col, qty in wd.get("recovered_pigments", {}).items():
            add_in("collector_recover", str(col), int(qty))

    for m in mixes:
        md = m.get("data", {})
        for col, qty in md.get("inputs", {}).items():
            add_out("color_mix_in", str(col), int(qty))
        if md.get("success"):
            add_in("color_mix_out", str(md.get("out_color", "")), int(md.get("out_qty", 0)))
        for col, qty in md.get("r11_refund", {}).items():
            add_in("mix_r11_refund", str(col), int(qty))

    for b in builds:
        bd = b.get("data", {})
        act = str(bd.get("action", "build"))
        for col, qty in bd.get("cost", {}).items():
            add_out(act, str(col), int(qty))
        ref_col = str(bd.get("refund_color", ""))
        if ref_col:
            add_in("merge_refund", ref_col, 1)

    for r in repairs:
        rd = r.get("data", {})
        add_out("repair_wall", str(rd.get("pigment_id", "white")), int(rd.get("cost", 1)))

    for rc in recycles:
        rcd = rc.get("data", {})
        add_in("bench_recycle", str(rcd.get("gain_color", "black")), int(rcd.get("gain_qty", 1)))

    for t in tax_events:
        td = t.get("data", {})
        add_out("tax", "black", int(td.get("paid_black", 0)))
        add_out("tax", "white", int(td.get("paid_white", 0)))

    for sh in shop_events:
        shd = sh.get("data", {})
        if shd.get("action") == "buy":
            add_out("shop", "black", int(shd.get("cost_black", 0)))
            add_out("shop", "white", int(shd.get("cost_white", 0)))

    end_pigments: dict[str, int] = {}
    if run_end:
        end_pigments = {str(k): int(v) for k, v in run_end.get("data", {}).get("pigments", {}).items()}
    else:
        for e in reversed(events):
            ed = e.get("data", {})
            if "pigments_after" in ed:
                end_pigments = {str(k): int(v) for k, v in ed["pigments_after"].items()}
                break
            if "pigments" in ed:
                end_pigments = {str(k): int(v) for k, v in ed["pigments"].items()}
                break

    all_cols = _ordered_colors(set(start_pigments.keys()) | set(income_tot.keys()) | set(spend_tot.keys()) | set(end_pigments.keys()))
    if all_cols:
        print("| Color | Start | +Income | -Spend | Net Flow | End |")
        print("| :--- | ---: | ---: | ---: | ---: | ---: |")
        for col in all_cols:
            st = int(start_pigments.get(col, 0))
            inc = int(income_tot.get(col, 0))
            spd = int(spend_tot.get(col, 0))
            end_v = int(end_pigments.get(col, st + inc - spd))
            net = inc - spd
            print(f"| `{col}` | {st} | +{inc} | -{spd} | {net:+d} | {end_v} |")

    print(f"- **Income by Source:** `{ {k: dict(v) for k, v in income_by_src.items() if v} }`")
    print(f"- **Spend by Action:** `{ {k: dict(v) for k, v in spend_by_src.items() if v} }`")

    if spins:
        n_sp = len(spins)
        avg_blk_net = (income_by_src["spin_yield"]["black"] - spend_by_src["spin_cost"]["black"]) / n_sp
        avg_wht_net = (income_by_src["spin_yield"]["white"] - spend_by_src["spin_cost"]["white"]) / n_sp
        avg_colored = sum(v for k, v in income_by_src["spin_yield"].items() if k not in ("black", "white")) / n_sp
        print(
            f"- **Gamble (`{n_sp}` spins):** Avg Net/Spin `Blk {avg_blk_net:+.2f}, Wht {avg_wht_net:+.2f}`, Avg Chromatic Yield `{avg_colored:.2f}` "
            f"| Tiers `{dict(tier_counts)}` | Recipes `{spin_recipes}` | Builder Drafts `{spin_builder_drafts}` | Research Unlocks `{spin_research}`"
        )
    if mixes:
        ok_m = sum(1 for m in mixes if m["data"].get("success"))
        print(f"- **Color Mixing:** `{ok_m}/{len(mixes)}` succeeded (`{ok_m / len(mixes) * 100.0:.1f}%`) | New Discoveries `{sum(1 for m in mixes if m['data'].get('new_discovery'))}`")
    if draft_syms or draft_builders or draft_relics or deck_removes or research:
        picks = sum(1 for d in draft_syms if d["data"].get("action") == "pick")
        skips = sum(1 for d in draft_syms if d["data"].get("action") == "skip")
        rerolls = sum(1 for d in draft_syms if d["data"].get("action") == "reroll")
        b_picks = [f"{b['data'].get('kind')}:{b['data'].get('picked')}" for b in draft_builders]
        r_picks = [str(d["data"].get("picked")) for d in draft_relics if d["data"].get("action") == "pick"]
        print(
            f"- **Drafts & Deck:** Symbols Pick `{picks}` / Skip `{skips}` / Reroll `{rerolls}` / Removed `{len(deck_removes)}` "
            f"| Builder `{b_picks}` | Relics `{r_picks}` | Research `{[r['data'].get('id') for r in research]}`"
        )
    if tax_events:
        print(f"- **Tax History:** `{[ {'wave': t.get('wave'), 'cycle': t.get('cycle'), **t.get('data', {})} for t in tax_events ]}`")
    if shop_events:
        buys = [s["data"] for s in shop_events if s["data"].get("action") == "buy"]
        print(f"- **Shop Buys (`{len(buys)}`):** `{buys}`")

    # 2. Combat Damage, DPS & Mechanics
    print("\n## 2. Combat Damage, DPS & Mechanics")
    total_dur = sum(float(w["data"].get("duration_s", 0.0)) for w in wave_ends)
    dmg_src: defaultdict[str, float] = defaultdict(float)
    dmg_col: defaultdict[str, float] = defaultdict(float)
    total_spawned: Counter[str] = Counter()
    total_killed: Counter[str] = Counter()
    total_leaked: Counter[str] = Counter()
    total_stolen_esc: Counter[str] = Counter()
    total_dodges = 0
    total_breach_towers = 0

    for w in wave_ends:
        wd = w["data"]
        for k, v in wd.get("damage_by_source", {}).items():
            dmg_src[k] += float(v)
        for k, v in wd.get("damage_by_color", {}).items():
            dmg_col[k] += float(v)
        for k, v in wd.get("enemies_spawned", {}).items():
            total_spawned[k] += int(v)
        for k, v in wd.get("enemies_killed", {}).items():
            total_killed[k] += int(v)
        for k, v in wd.get("enemies_leaked", {}).items():
            total_leaked[k] += int(v)
        for k, v in wd.get("pigments_stolen_escaped", {}).items():
            total_stolen_esc[k] += int(v)
        total_dodges += int(wd.get("tall_grass_dodges", 0))
        total_breach_towers += int(wd.get("towers_destroyed_breach", 0))

    grand_dmg = sum(dmg_src.values())
    if dmg_src:
        print("| Source | Total Damage | Share | Avg DPS |")
        print("| :--- | ---: | ---: | ---: |")
        for src, val in sorted(dmg_src.items(), key=lambda kv: kv[1], reverse=True):
            share = (val / grand_dmg * 100.0) if grand_dmg > 0 else 0.0
            dps = (val / total_dur) if total_dur > 0 else 0.0
            print(f"| `{src}` | {val:.1f} | {share:.1f}% | {dps:.1f} |")
    else:
        print("- *(No completed wave combat damage recorded yet)*")

    print(f"- **Damage by Color:** `{ {k: round(v, 1) for k, v in sorted(dmg_col.items(), key=lambda kv: kv[1], reverse=True)} }`")
    print(
        f"- **Enemies:** Spawned `{sum(total_spawned.values())}` `{dict(total_spawned)}` | Killed `{sum(total_killed.values())}` "
        f"| Leaked `{sum(total_leaked.values())}` `{dict(total_leaked)}`"
    )
    print(f"- **Battlefield Events:** Tall-Grass Dodges `{total_dodges}` | Breach Towers Lost `{total_breach_towers}` | Pigments Stolen & Escaped `{dict(total_stolen_esc)}`")

    # 3. Per-Wave Curve
    if wave_ends:
        print("\n## 3. Per-Wave Curve & Bottlenecks")
        print("| Wave (Cycle) | Result | Dur | Spins | Spawn/Kill/Leak | HP Lost | Wall Dmg / Breaches | Combat +B/+W | Page Color | End B/W |")
        print("| :--- | :--- | ---: | ---: | :---: | ---: | :--- | :---: | ---: | :---: |")
        for w in wave_ends:
            wd = w["data"]
            sp_c = sum(int(v) for v in wd.get("enemies_spawned", {}).values())
            kl_c = sum(int(v) for v in wd.get("enemies_killed", {}).values())
            lk_c = sum(int(v) for v in wd.get("enemies_leaked", {}).values())
            wdmg = sum(float(v) for v in wd.get("wall_dmg_taken", {}).values())
            br_cnt = len(wd.get("walls_breached", []))
            br_tag = f" ({br_cnt} BREACH!)" if br_cnt > 0 else ""
            b_add = int(wd.get("black_earned", 0))
            w_add = int(wd.get("white_earned", 0))
            pa = wd.get("pigments_after", {})
            print(
                f"| W{w.get('wave', w.get('stage'))} (C{w.get('cycle')}) | `{wd.get('result', '?')}` "
                f"| {float(wd.get('duration_s', 0.0)):.1f}s | {int(wd.get('spins_in_prep', 0))} "
                f"| {sp_c}/{kl_c}/{lk_c} | -{int(wd.get('city_hp_lost', 0))} | {wdmg:.0f}{br_tag} "
                f"| +{b_add}B / +{w_add}W | {int(wd.get('page_color_pct', 0))}% | {pa.get('black', 0)}B / {pa.get('white', 0)}W |"
            )

    return 0


def analyze_legacy_log(log_path: Path, events: list[dict]) -> int:
    run_start = next((e for e in events if e.get("ev") == "run_start"), None)
    run_end = next((e for e in reversed(events) if e.get("ev") == "run_end"), None)
    spins = [e for e in events if e.get("ev") == "spin"]
    econ_actions = [e for e in events if e.get("ev") == "econ_action"]
    unit_actions = [e for e in events if e.get("ev") == "unit_action"]
    shop_events = [e for e in events if e.get("ev") == "shop"]
    tax_events = [e for e in events if e.get("ev") == "tax"]
    wave_ends = [e for e in events if e.get("ev") == "wave_end"]

    print(f"# Playtest Balance Report (Legacy Schema 1): `{log_path.name}`")
    print(f"- **Path:** `{log_path}` | **Events:** `{len(events)}` | **Duration:** `{events[-1].get('ts', 0)}s`")
    if run_start:
        rs = run_start.get("data", {})
        print(f"- **Start:** Faction `{rs.get('faction', '?')}` | Seed `{rs.get('seed', '?')}` | Initial Res: `{rs.get('res', {})}`")
    if run_end:
        re_d = run_end.get("data", {})
        print(f"- **Outcome:** `{re_d.get('outcome', '?')}` at Map `{run_end.get('map')}` Stage `{run_end.get('stage')}` | Waves `{re_d.get('waves_cleared', len(wave_ends))}` | Spins `{re_d.get('total_spins', len(spins))}`")
    spin_cost_total = sum(int(e["data"].get("cost", 0)) for e in spins)
    spin_g = sum(int(e["data"].get("yield", {}).get("g", 0)) for e in spins)
    combat_g = sum(int(w["data"].get("combat_gold", 0)) for w in wave_ends)
    clear_g = sum(int(w["data"].get("clear_gold", 0)) for w in wave_ends)
    merge_g = sum(int(u["data"].get("bonus_g", 0)) for u in unit_actions)
    sell_g = sum(int(a["data"].get("gain_g", 0)) for a in econ_actions)
    shop_g = sum(int(s["data"].get("g", 0)) for s in shop_events)
    tax_g = sum(int(t["data"].get("gold_before", 0)) - int(t["data"].get("gold_after", 0)) for t in tax_events)
    print(f"- **Legacy Gold Flow:** Income `+{spin_g + combat_g + clear_g + merge_g + sell_g}G` | Spin Cost `-{spin_cost_total}G` | Shop `-{shop_g}G` | Tax `-{tax_g}G`")
    return 0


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

    if is_color_schema(events):
        return analyze_color_log(log_path, events)
    return analyze_legacy_log(log_path, events)


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
