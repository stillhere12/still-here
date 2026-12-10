#!/usr/bin/env python3
"""Pull the companions' pixel art and palettes out of PixelArt.swift.

Writes sprites.json next to this script: for each mascot, its busy and
rest loops (fps, frames as index grids, enclosed "hole" cells) and its
light and dark palettes. Also writes svg/<mascot>-<loop>-<frame>.svg, one
crisp SVG per frame, one <path> per colour.
"""
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
SRC = HERE.parents[1] / "Sources" / "StillHereCore" / "PixelArt.swift"

text = SRC.read_text()

# --- sprites -----------------------------------------------------------
sprite_re = re.compile(
    r'public static let (\w+?)(Busy|Rest) = PixelSprite\(fps: ([\d.]+), legend: "([^"]+)", \[(.*?)\n    \]\)',
    re.S,
)
frame_re = re.compile(r"\[(.*?)\]", re.S)
row_re = re.compile(r'"([^"]*)"')

sprites = {}
for m in sprite_re.finditer(text):
    name, loop, fps, legend, body = m.group(1), m.group(2).lower(), float(m.group(3)), m.group(4), m.group(5)
    index = {c: i for i, c in enumerate(legend)}
    frames = []
    for fm in frame_re.finditer(body):
        rows = row_re.findall(fm.group(1))
        if not rows:
            continue
        grid = [[index.get(c, 1) for c in row] for row in rows]
        frames.append(grid)
    sprites.setdefault(name, {})[loop] = {"fps": fps, "frames": frames}

# --- palettes ----------------------------------------------------------
pal_re = re.compile(
    r"static let (\w+) = PixelPalette\(\[([^\]]+)\](?:, hole: (0x[0-9A-Fa-f]+))?(?:, lid: (0x[0-9A-Fa-f]+))?\)"
)
palettes = {}
for m in pal_re.finditer(text):
    key = m.group(1)
    inks = ["#" + h.strip()[2:].upper() for h in m.group(2).split(",")]
    hole = "#" + m.group(3)[2:].upper() if m.group(3) else None
    lid = "#" + m.group(4)[2:].upper() if m.group(4) else None
    palettes[key] = {"inks": inks, "hole": hole, "lid": lid}


def enclosed(grid):
    """Empty cells walled in on all four sides (eyes cut out of a face)."""
    h, w = len(grid), len(grid[0])
    outside = [[False] * w for _ in range(h)]
    stack = []

    def reach(x, y):
        if grid[y][x] == 0 and not outside[y][x]:
            outside[y][x] = True
            stack.append((x, y))

    for x in range(w):
        reach(x, 0)
        reach(x, h - 1)
    for y in range(h):
        reach(0, y)
        reach(w - 1, y)
    while stack:
        x, y = stack.pop()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h:
                reach(nx, ny)
    return [[grid[y][x] == 0 and not outside[y][x] for x in range(w)] for y in range(h)]


def paths(grid, holes, inks, hole_color):
    """{colour: path-d} with one run-length rectangle per horizontal run."""
    out = {}
    h, w = len(grid), len(grid[0])
    for y in range(h):
        x = 0
        while x < w:
            v = grid[y][x]
            is_hole = holes[y][x]
            if v == 0 and not is_hole:
                x += 1
                continue
            color = hole_color if is_hole else inks[v - 1]
            if color is None:
                x += 1
                continue
            start = x
            while x < w and grid[y][x] == v and holes[y][x] == is_hole:
                x += 1
            out.setdefault(color, []).append(f"M{start} {y}h{x - start}v1h-{x - start}z")
    return {c: "".join(d) for c, d in out.items()}


result = {}
svg_dir = HERE / "svg"
svg_dir.mkdir(exist_ok=True)
for name, loops in sprites.items():
    light = palettes.get(name)
    dark = palettes.get(name + "Dark")
    entry = {"palette": light, "paletteDark": dark, "loops": {}}
    for loop, data in loops.items():
        frames = []
        for i, grid in enumerate(data["frames"]):
            holes = enclosed(grid)
            p = paths(grid, holes, light["inks"], light["hole"])
            frames.append({"grid": ["".join(str(v) for v in row) for row in grid],
                           "holes": ["".join("1" if c else "0" for c in row) for row in holes],
                           "paths": p})
            svg = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" shape-rendering="crispEdges">']
            for color, d in p.items():
                svg.append(f'<path fill="{color}" d="{d}"/>')
            svg.append("</svg>")
            (svg_dir / f"{name}-{loop}-{i}.svg").write_text("".join(svg))
        entry["loops"][loop] = {"fps": data["fps"], "frames": frames}
    result[name] = entry

(HERE / "sprites.json").write_text(json.dumps(result, indent=1))
summary = {n: {l: len(v["frames"]) for l, v in e["loops"].items()} for n, e in result.items()}
print(json.dumps(summary))
print("palettes:", sorted(palettes))
sys.exit(0 if len(result) == 11 else 1)
