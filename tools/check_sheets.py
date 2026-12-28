#!/usr/bin/env python3
"""Fails if any animation on any figure's sheet does not visibly move."""
import glob, sys
from pathlib import Path
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from models import ANIMS  # noqa: E402

# least changed pixels, against standing still, for each animation
NEED = {"idle": 8, "walk": 40, "attack": 60, "cast": 50, "hit": 30, "death": 150, "block": 30, "dodge": 40}
ROOT = Path(__file__).resolve().parents[1]
COLS = sum(n for _, n in ANIMS)
sheets = sorted(glob.glob(str(ROOT / "assets/enemies/*.png")) + glob.glob(str(ROOT / "assets/characters/body_*.png"))
                + glob.glob(str(ROOT / "assets/characters/npc_*.png")))
failed = 0
for path in sheets:
    a = np.asarray(Image.open(path).convert("RGBA"), np.int16)
    h, w = a.shape[0] // 8, a.shape[1] // COLS
    cell = lambda d, c: a[d * h:(d + 1) * h, c * w:(c + 1) * w]
    start = 0
    for name, count in ANIMS:
        for d in range(8):
            moved = max(int((np.abs(cell(d, start + i) - cell(d, 0)).sum(2) > 40).sum()) for i in range(count))
            if moved < NEED[name]:
                print(f"FAIL  {Path(path).stem}: {name}, direction {d}: {moved} pixels")
                failed += 1
        start += count
print(f"{len(sheets)} sheets, {failed} failures")
sys.exit(1 if failed else 0)
