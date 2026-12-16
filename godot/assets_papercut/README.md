# Aethel paper-cut asset set

This is an alternate visual set beside `godot/assets`. It does not replace the
active assets or alter any Godot scene.

- `258` PNG files mirror the source relative paths and canvas dimensions,
  including the latest `54` UI additions.
- `4` animation metadata JSON files mirror the source sheets.
- `preview.html` compares each original PNG with its paper-cut counterpart.
- `manifest.json` records the source image batch for every generated asset.
- `qa.json` records inventory and dimension checks.
- `../../raw_assets/papercut_batches/` holds the AI reference and generated
  atlases; `tools/prepare_papercut_atlases.py` and
  `tools/extract_papercut_atlases.py` reproduce the packing and extraction.
- `../../raw_assets/papercut_stacks/index.html` shows ten experimental tower
  turntables built from four-view sheets with `sprite-stacking`.

Art source: Codex host `image_gen`, with the existing game PNGs as identity
references. Paper style references are in `previews/paper_cut_trial/`.

## Review before using in game

The PNGs match the current game's small canvases. At 16–48 pixels, fine paper
layer detail becomes subtle. The active Godot UI and battlefield set
`TEXTURE_FILTER_NEAREST`, so a paper-cut release needs a renderer check at game
scale. The 9-patch UI components need a stretch test, animation strips need
frame and loop review, and painted battlefield plates need a path alignment
check. The tower stacks are visual trials; the current Godot renderer does not
load their slice strips.
