#!/usr/bin/env python3
"""Build approved_assets/aethel_v6_assets_preview.html showing Map 1 Horde plate, 24 new static assets, and 4 live GIF + PNG strip animations."""

from __future__ import annotations

import base64
from pathlib import Path
from PIL import Image


def data_uri(path: Path) -> str:
    ext = path.suffix.lower().lstrip(".")
    mime = "image/gif" if ext == "gif" else "image/png"
    b64 = base64.b64encode(path.read_bytes()).decode("ascii")
    return f"data:{mime};base64,{b64}"


def main() -> None:
    root = Path("approved_assets/aethel")
    out_html = Path("approved_assets/aethel_v6_assets_preview.html")

    plate_path = root / "env" / "aethel_horde_map1_plate.png"
    plate_html = ""
    if plate_path.exists():
        plate_html = f"""
        <section class="group">
          <h2>Bản đồ nền Horde Siege Map 1 (420×220 native · hiển thị 2× Nearest Neighbor)</h2>
          <div style="text-align:center; padding:8px; background:#0d1118; border-radius:8px; border:1px solid #3a4258;">
            <img class="px" src="{data_uri(plate_path)}" width="840" height="440" alt="Horde Map 1 Plate" style="max-width:100%; height:auto;" />
          </div>
        </section>
        """

    anim_items = [
        ("Kỵ Sĩ Vanguard (Hero)", root / "heroes" / "aethel_hero_vanguard_sheet.png", root / "heroes" / "aethel_hero_vanguard_sheet.gif"),
        ("Cung Thần Lyra (Hero)", root / "heroes" / "aethel_hero_lyra_sheet.png", root / "heroes" / "aethel_hero_lyra_sheet.gif"),
        ("Goblin Bầy Đông (Quái)", root / "enemies" / "enemy_goblin_sheet.png", root / "enemies" / "enemy_goblin_sheet.gif"),
        ("Kỵ Sĩ Dơi Bay (Quái)", root / "enemies" / "enemy_bat_rider_sheet.png", root / "enemies" / "enemy_bat_rider_sheet.gif"),
    ]
    anim_cards = []
    for title, sheet_p, gif_p in anim_items:
        if not sheet_p.exists() or not gif_p.exists():
            continue
        with Image.open(sheet_p) as im:
            sw, sh = im.size
        anim_cards.append(f"""
          <div class="anim-card">
            <div class="name">{title}</div>
            <div style="display:flex; align-items:center; justify-content:center; gap:14px; flex-wrap:wrap; width:100%;">
              <div class="stage grass-bg" style="width:128px; min-height:110px;">
                <img class="px" src="{data_uri(gif_p)}" width="96" height="96" alt="{title} GIF" />
              </div>
              <div style="display:flex; flex-direction:column; gap:6px; align-items:center;">
                <div class="stage slot-bg" style="min-height:64px; padding:8px 12px;">
                  <img class="px" src="{data_uri(sheet_p)}" width="{sw * 2}" height="{sh * 2}" alt="{title} Strip 2x" />
                </div>
                <span class="dim">{sheet_p.name} ({sw}×{sh} px · 4 frames: Idle / Walk / Attack / Skill-Hit)</span>
              </div>
            </div>
          </div>
        """)

    groups = [
        ("Tường Thành 3 Cấp + Vỡ (48×48 px)", [
            root / "env" / "wall_wood.png",
            root / "env" / "wall_stone.png",
            root / "env" / "wall_steel.png",
            root / "env" / "wall_breach.png",
        ], 2, "grass-bg"),
        ("5 Công Sự Phụ Trợ (32×32 px)", [
            root / "forts" / "fort_barricade.png",
            root / "forts" / "fort_oil_trench.png",
            root / "forts" / "fort_trap.png",
            root / "forts" / "fort_repair_post.png",
            root / "forts" / "fort_beacon.png",
        ], 2, "grass-bg"),
        ("5 Vật Liệu Đặc Biệt SpecMat + 2 Hero Mới Bram & Seraphina (32×32 px)", [
            root / "spec" / "spec_fire.png",
            root / "spec" / "spec_frost.png",
            root / "spec" / "spec_storm.png",
            root / "spec" / "spec_aegis.png",
            root / "spec" / "spec_royal.png",
            root / "heroes" / "aethel_hero_bram.png",
            root / "heroes" / "aethel_hero_seraphina.png",
        ], 2, "slot-bg"),
        ("8 Symbol Cốt Lõi Chặng 1 Mới (32×32 px)", [
            root / "symbols" / "sym_miner.png",
            root / "symbols" / "sym_wall_mason.png",
            root / "symbols" / "sym_sunstone.png",
            root / "symbols" / "sym_refinery.png",
            root / "symbols" / "sym_forester.png",
            root / "symbols" / "sym_bronze_arrow.png",
            root / "symbols" / "sym_war_drum.png",
            root / "symbols" / "sym_dove.png",
        ], 2, "slot-bg"),
    ]

    static_html = []
    total_static = 0
    for gtitle, files, scale, bg in groups:
        cards = []
        for f in files:
            if not f.exists():
                continue
            total_static += 1
            with Image.open(f) as im:
                w, h = im.size
            cards.append(f"""
              <div class="item">
                <div class="stage {bg}">
                  <img class="px" src="{data_uri(f)}" width="{w * scale}" height="{h * scale}" alt="{f.stem}" />
                  <img class="px" src="{data_uri(f)}" width="{w}" height="{h}" alt="{f.stem} 1x" />
                </div>
                <div class="name">{f.name}</div>
                <div class="dim">{w}×{h} px</div>
              </div>
            """)
        static_html.append(f"""
          <section class="group">
            <h2>{gtitle} ({len(cards)})</h2>
            <div class="grid">{''.join(cards)}</div>
          </section>
        """)

    html = f"""<!DOCTYPE html>
<html lang="vi">
<head>
  <meta charset="UTF-8" />
  <title>Aethel v6 Horde Siege — Assets & Live Animations Preview</title>
  <style>
    body {{ margin:0; padding:20px; background:#0f1117; color:#f1f5f9; font-family:system-ui,sans-serif; }}
    .wrap {{ max-width:1320px; margin:0 auto; }}
    header {{ padding:14px 18px; background:#181c26; border:1px solid #3a4258; border-radius:12px; margin-bottom:16px; }}
    h1 {{ margin:0; font-size:18px; }}
    .sub {{ color:#94a3b8; font-size:13px; margin-top:4px; }}
    .group {{ background:#181c26; border:1px solid #3a4258; border-radius:12px; padding:14px 16px; margin-bottom:14px; }}
    h2 {{ margin:0 0 12px; font-size:15px; color:#fde68a; }}
    .grid {{ display:grid; grid-template-columns:repeat(auto-fill, minmax(175px, 1fr)); gap:10px; }}
    .anim-grid {{ display:grid; grid-template-columns:repeat(auto-fit, minmax(460px, 1fr)); gap:12px; }}
    .item, .anim-card {{ background:#12151d; border:1px solid #2e3446; border-radius:8px; padding:10px; display:flex; flex-direction:column; align-items:center; gap:6px; }}
    .stage {{ width:100%; min-height:96px; border-radius:6px; display:flex; align-items:center; justify-content:center; gap:10px; padding:8px; }}
    .grass-bg {{ background:radial-gradient(circle at 50% 60%, #358f4d 0%, #2b6333 70%, #1c4226 100%); border:1px solid #4e7d4b; }}
    .slot-bg {{ background:#2c231c; border:2px solid #6e5638; }}
    img.px {{ image-rendering:pixelated; image-rendering:crisp-edges; }}
    .name {{ font:11.5px ui-monospace,monospace; color:#fde68a; font-weight:700; text-align:center; }}
    .dim {{ font:10.5px ui-monospace,monospace; color:#94a3b8; text-align:center; }}
  </style>
</head>
<body>
<div class="wrap">
  <header>
    <h1>Vương Quốc Aethel (v6 Horde Siege) — Tài Nguyên Mới &amp; 4 Sprite-Sheet Hoạt Hình</h1>
    <div class="sub">Gồm <strong>1</strong> Map Plate (420×220), <strong>{total_static}</strong> sprite tĩnh mới (Tường, Công sự, SpecMat, 2 Hero mới, 8 Symbols) và <strong>{len(anim_cards)}</strong> Sprite-Sheet 4 frame (128×32 PNG + GIF chạy thử + JSON).</div>
  </header>
  {plate_html}
  <section class="group">
    <h2>4 Sprite-Sheet Hoạt Hình 4-Frame (GIF chạy thử bên trái · Strip 128×32 bên phải)</h2>
    <div class="anim-grid">{''.join(anim_cards)}</div>
  </section>
  {''.join(static_html)}
</div>
</body>
</html>
"""
    out_html.write_text(html, encoding="utf-8")
    print(f"v6 preview -> {out_html} (static={total_static}, anims={len(anim_cards)})")


if __name__ == "__main__":
    main()
