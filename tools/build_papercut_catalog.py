"""Build an interactive local comparison page for the alternate Godot assets."""
from __future__ import annotations

import html
import json
import shutil
from collections import Counter
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "godot" / "assets"
DEST = ROOT / "godot" / "assets_papercut"
WORK = ROOT / "raw_assets" / "papercut_batches"


def build():
    source_png = sorted(SOURCE.rglob("*.png"))
    output_png = sorted(DEST.rglob("*.png"))
    original = {p.relative_to(SOURCE).as_posix(): p for p in source_png}
    generated = {p.relative_to(DEST).as_posix(): p for p in output_png}
    missing = sorted(original.keys() - generated.keys())
    extra = sorted(generated.keys() - original.keys())
    mismatch = [k for k in original.keys() & generated.keys() if Image.open(original[k]).size != Image.open(generated[k]).size]
    for source_meta in SOURCE.rglob("*.json"):
        target = DEST / source_meta.relative_to(SOURCE)
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source_meta, target)
    manifest = json.loads((DEST / "manifest.json").read_text(encoding="utf-8"))
    batch_by_path = {a["path"]: a["batch"] for a in manifest["assets"]}
    cards = []
    for rel, source in original.items():
        if rel not in generated:
            continue
        category = rel.split("/")[0]
        width, height = Image.open(source).size
        batch = batch_by_path.get(rel, "")
        is_wide = width >= 200
        cards.append(f'''<article class="card {'wide' if is_wide else ''}" data-category="{category}" data-search="{html.escape(rel.lower())}">
          <div class="name">{html.escape(rel)} <small>{width}×{height}</small></div>
          <div class="pair"><div><span>Đang dùng</span><div class="stage"><img class="old" src="../assets/{rel}" loading="lazy" alt="Asset gốc {html.escape(rel)}"></div></div>
          <div><span>Giấy cắt lớp</span><div class="stage"><img src="{rel}" loading="lazy" alt="Asset giấy cắt {html.escape(rel)}"></div></div></div>
          <div class="foot"><a href="{rel}">Mở PNG</a><a href="../../raw_assets/papercut_batches/{batch}_generated.png">Ảnh nguồn AI</a></div>
        </article>''')
    counts = Counter(k.split("/")[0] for k in original)
    buttons = '<button type="button" class="active" data-filter="all">Tất cả</button>' + ''.join(
        f'<button type="button" data-filter="{cat}">{cat} · {count}</button>' for cat, count in sorted(counts.items())
    )
    document = '''<!doctype html><html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Aethel · Toàn bộ asset giấy cắt lớp</title><style>
:root{font-family:system-ui,sans-serif;background:#eee1c8;color:#382a24}*{box-sizing:border-box}body{margin:0}main{max-width:1500px;margin:auto;padding:24px 20px 70px}
header{background:#fff8e8;border:1px solid #d2b997;border-radius:17px;padding:22px 25px;box-shadow:0 6px 0 #d4bb99}h1{margin:0 0 6px;font-size:clamp(26px,3vw,40px)}p{margin:5px 0;line-height:1.5;color:#735c48}.count{font-weight:800;color:#894924}
.toolbar{position:sticky;top:0;z-index:2;background:#eee1c8ef;padding:15px 0 10px;backdrop-filter:blur(8px)}input{font:inherit;width:100%;max-width:360px;padding:10px 12px;border-radius:9px;border:1px solid #aa906d;background:#fff9ed;color:#382a24}
.filters{display:flex;gap:6px;overflow:auto;margin-top:9px;padding-bottom:5px}button{font:inherit;white-space:nowrap;background:#fff8e9;border:1px solid #b99a72;padding:7px 11px;border-radius:8px;cursor:pointer}button.active{background:#8d4c2c;color:#fff}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(300px,1fr));gap:14px}.card{min-width:0;background:#fff9ec;border:1px solid #d1b896;border-radius:12px;padding:12px;box-shadow:0 4px 0 #d9c09e}.card.wide{grid-column:span 2}.name{font:700 13px ui-monospace,monospace;word-break:break-word;min-height:34px}.name small{float:right;color:#8c735d;font-size:11px}.pair{display:grid;grid-template-columns:1fr 1fr;gap:8px}.pair span{display:block;text-align:center;font-size:11px;color:#82694e;font-weight:700;margin:3px 0 7px}
.stage{height:170px;background:linear-gradient(135deg,#d7caa9,#eee7d5);display:grid;place-items:center;overflow:hidden;border-radius:8px;padding:8px}.stage img{max-width:100%;max-height:100%;object-fit:contain;image-rendering:auto}.card:not(.wide) .stage img{width:120px;height:120px}.stage img.old{image-rendering:pixelated}.wide .stage{height:230px}.foot{display:flex;gap:14px;margin-top:9px;font-size:12px}a{color:#8a4429;font-weight:700}.hidden{display:none!important}
@media(max-width:650px){.card.wide{grid-column:auto}.grid{grid-template-columns:1fr}.stage,.wide .stage{height:155px}}
</style></head><body><main><header><h1>Aethel · asset giấy cắt lớp</h1><p><span class="count">''' + str(len(generated)) + '''/''' + str(len(original)) + ''' PNG</span> cùng tên, thư mục và kích thước với <code>godot/assets</code>. Bản gốc nằm bên trái, bản mới bên phải. Chỉ là bộ asset thay thế để duyệt, chưa đổi renderer hoặc scene Godot.</p><p>Ảnh nguồn AI được giữ theo lô; sprite sheet có 4 frame như bản gốc. Các tấm bản đồ cần kiểm tra lại lối đi trong game trước khi sử dụng.</p></header>
<div class="toolbar"><p><a href="../../raw_assets/papercut_stacks/index.html">Xem 10 công trình xoay 360° ↗</a></p><input id="search" type="search" placeholder="Tìm tên asset…" aria-label="Tìm asset"><div class="filters">''' + buttons + '''</div><p id="shown"></p></div><div class="grid" id="grid">''' + '\n'.join(cards) + '''</div>
<script>let filter='all';const cards=[...document.querySelectorAll('.card')];const search=document.querySelector('#search');function update(){const term=search.value.trim().toLowerCase();let n=0;for(const c of cards){const show=(filter==='all'||c.dataset.category===filter)&&c.dataset.search.includes(term);c.classList.toggle('hidden',!show);if(show)n++}document.querySelector('#shown').textContent=n+' asset đang hiển thị'}for(const b of document.querySelectorAll('[data-filter]'))b.addEventListener('click',()=>{filter=b.dataset.filter;for(const x of document.querySelectorAll('[data-filter]'))x.classList.toggle('active',x===b);update()});search.addEventListener('input',update);update()</script></main></body></html>'''
    (DEST / "preview.html").write_text(document, encoding="utf-8")
    report = {"source_png": len(original), "generated_png": len(generated), "missing": missing, "extra": extra, "size_mismatch": mismatch, "copied_json": len(list(SOURCE.rglob("*.json"))), "categories": dict(sorted(counts.items()))}
    (DEST / "qa.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(json.dumps(report))


if __name__ == "__main__":
    build()
