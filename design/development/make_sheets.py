#!/usr/bin/env python3
"""Lay each companion loop out as one horizontal SVG sprite sheet.

sheets/<mascot>-<loop>.svg: frames side by side, 16 px each, so CSS can
step through them with background-position and steps(N, jump-none).
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
data = json.loads((HERE / "sprites.json").read_text())
out = HERE / "sheets"
out.mkdir(exist_ok=True)
meta = {}
for name, entry in data.items():
    for loop, info in entry["loops"].items():
        frames = info["frames"]
        n = len(frames)
        parts = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {16 * n} 16" width="{16 * n}" height="16" shape-rendering="crispEdges">']
        for i, fr in enumerate(frames):
            parts.append(f'<g transform="translate({16 * i} 0)">')
            for color, d in fr["paths"].items():
                parts.append(f'<path fill="{color}" d="{d}"/>')
            parts.append("</g>")
        parts.append("</svg>")
        (out / f"{name}-{loop}.svg").write_text("".join(parts))
        meta[f"{name}-{loop}"] = {"frames": n, "fps": info["fps"], "seconds": round(n / info["fps"], 3)}
(HERE / "sheets.json").write_text(json.dumps(meta, indent=1))
print(json.dumps(meta))
