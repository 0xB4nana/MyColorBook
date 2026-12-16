#!/usr/bin/env python3
"""Extract the tall 2.5D Royal Citadel Keep onto a crisp 128x224 transparent sprite."""

from __future__ import annotations

import argparse
from pathlib import Path
import numpy as np
from PIL import Image

from normalize_assets import remove_magenta_bg


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("src", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--width", type=int, default=128)
    parser.add_argument("--height", type=int, default=224)
    args = parser.parse_args()

    im = Image.open(args.src).convert("RGBA")
    arr = remove_magenta_bg(np.array(im))
    clean = Image.fromarray(arr, mode="RGBA")
    bbox = clean.getbbox()
    if bbox is None:
        raise RuntimeError("Empty citadel extraction after chroma-key")
    cropped = clean.crop(bbox)

    # Fit into target pixel grid preserving aspect using nearest-neighbor
    cw, ch = cropped.size
    scale = min((args.width - 4) / max(1, cw), (args.height - 4) / max(1, ch))
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))
    resized = cropped.resize((nw, nh), Image.Resampling.NEAREST)

    canvas = Image.new("RGBA", (args.width, args.height), (0, 0, 0, 0))
    px = (args.width - nw) // 2
    py = args.height - nh - 2
    canvas.paste(resized, (px, py), resized)

    args.out.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(args.out)
    print(f"2.5D Citadel -> {args.out} ({args.width}x{args.height}, sprite {nw}x{nh})")


if __name__ == "__main__":
    main()
