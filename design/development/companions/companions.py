#!/usr/bin/env python3
"""Three new companions for Still Here (penguin, snail, robot) in the house
style of Sources/StillHereCore/PixelArt.swift: 16x16 palette art, light
from the top left, '@' outlines, eyes cut out as holes.

  python3 companions.py sheet    # contact sheet PNG next to this file
  python3 companions.py swift    # Swift source for PixelArt.swift
"""
import struct
import sys
import zlib
from pathlib import Path

HERE = Path(__file__).resolve().parent
LEGEND = ".#@=+*z"

# z overlays copied from the owl's rest loop: frame 1 and frame 2.
Z1 = {(0, 12), (0, 13), (0, 14), (1, 14), (2, 13), (3, 12), (3, 13), (3, 14)}
Z2 = {(r, c + 1) for r, c in Z1}


def grid(rows):
    rows = list(rows)
    assert len(rows) == 16, len(rows)
    for r in rows:
        assert len(r) == 16, (r, len(r))
    return rows


def shift(rows, dx, keep=()):
    """Rows moved dx columns; rows whose index is in keep stay put."""
    out = []
    for i, r in enumerate(rows):
        if i in keep or dx == 0:
            out.append(r)
        elif dx < 0:
            assert r[:-dx].strip(".") == "", ("clips", r)
            out.append(r[-dx:] + "." * -dx)
        else:
            assert r[-dx:].strip(".") == "", ("clips", r)
            out.append("." * dx + r[:-dx])
    return grid(out)


def put(rows, edits):
    """edits: {row: "replacement row"}."""
    out = list(rows)
    for i, r in edits.items():
        out[i] = r
    return grid(out)


def cells(rows, pairs, ch):
    out = [list(r) for r in rows]
    for r, c in pairs:
        out[r][c] = ch
    return grid("".join(r) for r in out)


def with_z(rows, z):
    return cells(rows, z, "z")


# ------------------------------------------------------------------ penguin
PEN = grid([
    "................",
    ".....@@@@@@.....",
    "....@######@....",
    "...@#+#++###@...",
    "...@#+.++.+#@...",
    "...@#++**++#@...",
    "..@##++**++##@..",
    ".@=##++++++##=@.",
    ".@=##++++++##=@.",
    ".@=##++++++##=@.",
    "..@##++++++#=@..",
    "..@##++++++#=@..",
    "..@=#++++++#=@..",
    "...@=#++++#=@...",
    "....@**@@**@....",
    "................",
])
PEN_FLAP = put(PEN, {
    7: "@==##++++++##==@",
    8: "@@=##++++++##=@@",
    9: ".@@##++++++##@@.",
})
PEN_SLEEP_FACE = put(PEN, {4: "...@#+=++=+#@..."})
# Dozing: head sunk one row, a belly row gone, eyes shut.
PEN_SLEEP = grid(["................"] + PEN_SLEEP_FACE[:11] + PEN_SLEEP_FACE[12:])

penguin_busy = [PEN, shift(PEN, -1, keep={14}), PEN, shift(PEN, 1, keep={14}), PEN, PEN_FLAP, PEN, PEN_FLAP]
penguin_rest = [PEN_SLEEP, with_z(PEN_SLEEP, Z1), with_z(PEN_SLEEP, Z2), PEN_SLEEP]

# -------------------------------------------------------------------- snail
SNAIL = grid([
    "................",
    "................",
    "...........@.@..",
    "...........@.@..",
    "...@@@@@..@@@@@.",
    "..@#####@.@+++@.",
    ".@##@@@##@@+.+@.",
    ".@#@###@#@@+++@.",
    ".@#@#@@#=@@++*@.",
    ".@#@##@#=@@+++@.",
    ".@##@@#==@@+++@.",
    "..@#===#@@+++=@.",
    "..@@@@@@@++++=@.",
    "@+++++++++++++@.",
    ".@@@@@@@@@@@@@..",
    "................",
])
SNAIL_ANT_R = put(SNAIL, {2: "............@.@.", 3: "...........@.@.."})
SNAIL_ANT_L = put(SNAIL, {2: "..........@.@...", 3: "...........@.@.."})
# Inching forward: the head and the front of the foot reach one column further.
SNAIL_STRETCH = put(SNAIL, {
    2: "............@.@.",
    3: "............@.@.",
    4: "...@@@@@...@@@@@",
    5: "..@#####@..@+++@",
    6: ".@##@@@##@.@+.+@",
    7: ".@#@###@#@@@+++@",
    8: ".@#@#@@#=@@+++*@",
    9: ".@#@##@#=@@++++@",
    10: ".@##@@#==@@++++@",
    11: "..@#===#@@++++=@",
    12: "..@@@@@@@+++++=@",
    13: "@++++++++++++++@",
    14: ".@@@@@@@@@@@@@@.",
})
SNAIL_SLEEP = put(SNAIL, {2: "................", 3: "................", 6: ".@##@@@##@@+=+@."})

snail_busy = [SNAIL, SNAIL_ANT_R, SNAIL, SNAIL_ANT_L, SNAIL, SNAIL_STRETCH, SNAIL_STRETCH, SNAIL_ANT_R]
snail_rest = [SNAIL_SLEEP, with_z(SNAIL_SLEEP, Z1), with_z(SNAIL_SLEEP, Z2), SNAIL_SLEEP]

# -------------------------------------------------------------------- robot
BOT = grid([
    "......@**@......",
    ".......@@.......",
    "...@@@@@@@@@@...",
    "...@+######=@...",
    "...@+..##..=@...",
    "...@+######=@...",
    "...@+@@@@@@=@...",
    "...@@@@@@@@@@...",
    "......@==@......",
    "..@@@@@@@@@@@@..",
    ".@=@+######=@=@.",
    ".@=@+##**##=@=@.",
    ".@=@+######=@=@.",
    ".@@@+######=@@@.",
    "...@@@@@@@@@@...",
    "....@@@..@@@....",
])
EYES_L = "...@..##..#=@..."
EYES_R = "...@+#..##..@..."
ANT_OFF = "......@@@@......"
CHEST_OFF = ".@=@+######=@=@."
# Waving: the right arm swings up beside the head.
BOT_WAVE = put(BOT, {
    6: "...@+@@@@@@=@@@.",
    7: "...@@@@@@@@@@=@.",
    8: "......@==@..@=@.",
    9: "..@@@@@@@@@@@@@.",
    10: ".@=@+######=@...",
    11: ".@=@+##**##=@...",
    12: ".@=@+######=@...",
    13: ".@@@+######=@...",
})
BOT_SLEEP = put(BOT, {0: ANT_OFF, 4: "...@+@@##@@=@...", 11: CHEST_OFF})

robot_busy = [BOT, put(BOT, {4: EYES_L}), put(BOT, {4: EYES_L, 0: ANT_OFF}), BOT,
              put(BOT, {4: EYES_R}), put(BOT, {4: EYES_R, 0: ANT_OFF, 11: CHEST_OFF}), BOT_WAVE, BOT]
robot_rest = [BOT_SLEEP, with_z(BOT_SLEEP, Z1), with_z(BOT_SLEEP, Z2), BOT_SLEEP]

# ----------------------------------------------------------------- palettes
Z_LIGHT, Z_DARK = 0x7D90C2, 0xA3B4DE
COMPANIONS = {
    "penguin": dict(
        busy=penguin_busy, rest=penguin_rest, fps=5,
        busy_doc="Waddles from foot to foot and flaps now and then: dressed for the office.",
        rest_doc="Dozes standing up, beak on its chest.",
        light=[0x4B5878, 0x1E2333, 0x343E59, 0xF6F3EA, 0xF4A23B], dark=[0x5D6C92, 0x262C40, 0x46516F, 0xF6F3EA, 0xF4A23B],
        hole=0x1E2333, lid=0xD9D4C6),
    "snail": dict(
        busy=snail_busy, rest=snail_rest, fps=4,
        busy_doc="Feels around with its stalks and inches forward: slow and steady.",
        rest_doc="Pulls its stalks in and naps under the shell.",
        light=[0xD98A4C, 0x4B2E22, 0xA8622F, 0xEFE2B4, 0xF2A0A0], dark=[0xD98A4C, 0x4B2E22, 0xA8622F, 0xEFE2B4, 0xF2A0A0],
        hole=0x2B1A12, lid=0xD6C99A),
    "robot": dict(
        busy=robot_busy, rest=robot_rest, fps=5,
        busy_doc="Scans left and right, blinks its antenna and waves: processing.",
        rest_doc="Powered down: eyes and lights off.",
        light=[0xB9C4D6, 0x323B50, 0x8A97B0, 0xE6ECF6, 0xF07B6B], dark=[0xB9C4D6, 0x323B50, 0x8A97B0, 0xE6ECF6, 0xF07B6B],
        hole=0x5ED3C6, lid=0x323B50),
}


def enclosed(rows):
    """Empty cells walled in on all sides (eyes), like PixelSprite.enclosedCells."""
    out = {(r, c) for r in range(16) for c in range(16)}
    seen, stack = set(), []
    for i in range(16):
        for p in ((0, i), (15, i), (i, 0), (i, 15)):
            if rows[p[0]][p[1]] == "." and p not in seen:
                seen.add(p)
                stack.append(p)
    while stack:
        r, c = stack.pop()
        for rr, cc in ((r - 1, c), (r + 1, c), (r, c - 1), (r, c + 1)):
            if 0 <= rr < 16 and 0 <= cc < 16 and rows[rr][cc] == "." and (rr, cc) not in seen:
                seen.add((rr, cc))
                stack.append((rr, cc))
    return {(r, c) for (r, c) in out if rows[r][c] == "." and (r, c) not in seen}


def rgb(h):
    return ((h >> 16) & 255, (h >> 8) & 255, h & 255)


def png(path, w, h, pixels):
    raw = b"".join(b"\x00" + bytes(pixels[y * w * 3:(y + 1) * w * 3]) for y in range(h))

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)

    Path(path).write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                           + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def sheet(path, scale=6, gap=10):
    """Per companion: busy frames, rest frames, the menu-bar silhouette; on
    the pink ply, on carbon, and as a template on white."""
    pink, carbon, white, navy = rgb(0xF5CBD3), rgb(0x1D1E24), rgb(0xF9F9F6), rgb(0x20243A)
    rows_out = []
    for name, c in COMPANIONS.items():
        frames = c["busy"] + c["rest"]
        for mode in ("light", "dark", "tpl"):
            rows_out.append((name, mode, frames, c))
    cell = 16 * scale + gap
    W = gap + cell * 12
    H = gap + cell * len(rows_out)
    px = [0] * (W * H * 3)
    for ri, (name, mode, frames, c) in enumerate(rows_out):
        bg = pink if mode == "light" else carbon if mode == "dark" else white
        inks = [None] + [rgb(h) for h in (c["light"] if mode == "light" else c["dark"])] + [rgb(Z_LIGHT if mode == "light" else Z_DARK)]
        for fi, f in enumerate(frames):
            holes = enclosed(f)
            ox, oy = gap + fi * cell, gap + ri * cell
            for y in range(16 * scale):
                for x in range(16 * scale):
                    r, cc = y // scale, x // scale
                    ch = f[r][cc]
                    if mode == "tpl":
                        col = navy if ch != "." else bg
                    elif ch == ".":
                        col = rgb(c["hole"]) if (r, cc) in holes else bg
                    else:
                        col = inks[LEGEND.index(ch)]
                    i = ((oy + y) * W + ox + x) * 3
                    px[i:i + 3] = col
            # background strip between frames stays black
    png(path, W, H, px)
    return path


def swift():
    out = []
    for name, c in COMPANIONS.items():
        title = name.capitalize()
        out.append(f"    // MARK: {title}\n")
        for kind, frames, fps, doc in (("Busy", c["busy"], c["fps"], c["busy_doc"]), ("Rest", c["rest"], 1.25, c["rest_doc"])):
            out.append(f"    /// {doc}")
            out.append(f'    public static let {name}{kind} = PixelSprite(fps: {fps:g}, legend: "{LEGEND}", [')
            for f in frames:
                out.append("        [")
                out.extend(f'            "{r}",' for r in f)
                out.append("        ],")
            out.append("    ])\n")
    return "\n".join(out)


def inks():
    out = []
    for name, c in COMPANIONS.items():
        for dark in (False, True):
            cols = (c["dark"] if dark else c["light"]) + [Z_DARK if dark else Z_LIGHT]
            hexes = ", ".join(f"0x{h:06X}" for h in cols)
            out.append(f"    static let {name}{'Dark' if dark else ''} = PixelPalette([{hexes}], hole: 0x{c['hole']:06X}, lid: 0x{c['lid']:06X})")
        out.append("")
    return "\n".join(out)


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "sheet"
    if what == "sheet":
        print(sheet(HERE / "sheet.png"))
    elif what == "swift":
        print(swift())
    elif what == "inks":
        print(inks())
