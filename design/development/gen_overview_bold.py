#!/usr/bin/env python3
"""Overview options, round two: the canary print takes the whole page and
carries today's movement history. No panel duplicates (no Last nudge row,
no Stop after pills, no separate workday rule): a compact typed status and
one Stop button live inside each composition.

Same moment as round one: 15:45 on a 09:00-18:00 workday; away 11:02-11:20
(9 nudges), 13:10-14:40 (45) and since 15:31 (7 so far); one nudge every
2 min while away; 61 in all.

  python3 gen_overview_bold.py      # write the four boards and their previews
"""
import math

from kit import PLY, icon, page, write
from gen_settings import EXTRA, window
from gen_overview_options import MORE, preview, snap

START, END, NOW = 9.0, 18.0, 15.75
STRETCHES = [(11 + 2 / 60, 11 + 20 / 60), (13 + 10 / 60, 14 + 40 / 60), (15 + 31 / 60, NOW)]
CANARY = PLY["canary"]
THIN = "1px solid color-mix(in srgb,var(--ink) 38%,transparent)"
PW, PH = 840, 423          # the print; 1.5 pt frame, so 837 x 420 inside
IW, IH = PW - 3, PH - 3
SPR = ["cat-busy"]
STOP = f'<button type="button" class="btn on">{icon("pause", 13, 2)}Stop</button>'


def nudge_times(a, b):
    """One nudge every 2 min while away, the first 2 min after leaving."""
    n = int(round((b - a) * 30))
    return [a + (k + 1) / 30 for k in range(n)]


def rng(seed):
    s = [seed]

    def r():
        s[0] = s[0] * 16807 % 2147483647
        return s[0] / 2147483647
    return r


def status(size=22, align="left"):
    return (f'<h1 class="cp" style="margin:0;font-size:{size}px;line-height:1.1;font-weight:700;color:var(--carbon);text-align:{align}">Keeping your Mac awake</h1>'
            f'<p class="cp" style="margin:5px 0 0;font-size:14px;line-height:1.2;color:var(--sec);text-align:{align}">Work ends in 2 h 15 min</p>')


def print_box(inner):
    return (f'<div style="position:relative;width:{PW}px;height:{PH}px;box-sizing:border-box;flex:none;background:{CANARY};'
            f'border:1.5px solid var(--ink);overflow:hidden">{inner}</div>')


def cat(left, top, size=48, still=False, label=True):
    anim = ";animation:none;background-position:0 0" if still else ""
    return (f'<span class="sp cat-busy" aria-hidden="true" style="position:absolute;left:{left}px;top:{top}px;'
            f'width:{size}px;height:{size}px{anim}"></span>')


def bubble(left, bottom_y, width, text, box_h=IH):
    """A speech bubble whose bottom sits at bottom_y (box coordinates)."""
    return (f'<p class="bub v" style="position:absolute;left:{left}px;bottom:{box_h - bottom_y}px;width:{width}px;'
            f'box-sizing:border-box;margin:0;white-space:normal;line-height:1.3">{text}</p>')


# ------------------------------------------------------------ E. Pen trace
def trace_board():
    cx0, cy0 = 24, 92                     # the chart paper, print coordinates
    cw, ch = IW - 48, 220
    mid = ch / 2

    def X(t):
        return cw * (t - START) / (END - START)

    xn = X(NOW)
    r = rng(11)
    s = [f'<svg width="{cw}" height="{ch}" viewBox="0 0 {cw} {ch}" aria-hidden="true" '
         f'style="position:absolute;left:{cx0}px;top:{cy0}px;color:var(--ink);overflow:visible">']
    for i in range(37):                   # quarter hours, hours darker
        x = cw * i / 36
        s.append(f'<line x1="{x:.2f}" y1="0" x2="{x:.2f}" y2="{ch}" stroke="currentColor" stroke-opacity="{.24 if i % 4 == 0 else .10}"/>')
    for j in range(1, 8):
        y = ch * j / 8
        s.append(f'<line x1="0" y1="{y:.2f}" x2="{cw}" y2="{y:.2f}" stroke="currentColor" stroke-opacity=".10"/>')
    s.append(f'<line x1="0" y1="0" x2="{cw}" y2="0" stroke="currentColor" stroke-width="1.5"/>')
    s.append(f'<line x1="0" y1="{ch}" x2="{cw}" y2="{ch}" stroke="currentColor" stroke-width="1.5"/>')
    # the pen: flat at your desk, one swing up and down for every nudge
    pts = [(0.0, mid)]
    for a, b in STRETCHES:
        pts.append((X(a), mid))
        for t in nudge_times(a, b):
            x = min(X(t), xn - 1.6)
            pts.append((x - 1.2, mid - (34 + 50 * r())))
            pts.append((x + .2, mid + (26 + 40 * r())))
        pts.append((min(X(b) + 1.4, xn), mid))
    if pts[-1][0] < xn:
        pts.append((xn, mid))
    s.append('<polyline fill="none" stroke="currentColor" stroke-width="1.4" stroke-linejoin="round" points="'
             + " ".join(f"{x:.2f},{y:.2f}" for x, y in pts) + '"/>')
    s.append(f'<line x1="{xn:.2f}" y1="0" x2="{xn:.2f}" y2="{ch}" stroke="currentColor" stroke-opacity=".38"/>')
    s.append(f'<rect x="{xn - 3:.2f}" y="{mid - 3:.2f}" width="6" height="6" fill="currentColor"/>')
    s.append("</svg>")
    notes = [("11:02–11:20, 9 nudges", STRETCHES[0][0]), ("13:10–14:40, 45 nudges", STRETCHES[1][0]),
             ("15:31–now, 7 so far", STRETCHES[2][0])]
    for text, t in notes:
        s.append(f'<span class="v" style="position:absolute;left:{cx0 + X(t):.1f}px;top:{cy0 + ch - 21}px;font-size:11px;'
                 f'line-height:1;padding:1px 2px;background:{CANARY}">{text}</span>')
    for hh in range(int(START), int(END) + 1):
        s.append(f'<span class="tk" style="left:{cx0 + X(hh):.1f}px;top:{cy0 + ch + 9}px">{hh:02d}</span>')
    catx = snap(cx0 + xn - 24)
    s.append(cat(catx, cy0 - 48))
    s.append(bubble(catx + 60, cy0 - 22, IW - catx - 60 - 16, "Wiggling with purpose…"))
    s.append(f'<div style="position:absolute;left:24px;top:20px">{status()}</div>')
    s.append(f'''<div style="position:absolute;left:24px;right:24px;top:{cy0 + ch + 40}px;display:flex;align-items:center;justify-content:space-between;gap:24px">
      <div>
        <p class="cp" style="margin:0;font-size:15px;font-weight:700;color:var(--carbon)">61 nudges today, 0 clicks, 0 keys.</p>
        <p class="hint" style="margin:4px 0 0">A flat line means you were at your desk.</p>
      </div>
      {STOP}
    </div>''')
    return print_box("".join(s))


# ------------------------------------------------------- F. Sixty-one loops
def loops_board():
    cx, cy, R = 228, 196, 156
    A0, A1 = -150.0, 150.0

    def ang(t):
        return A0 + (A1 - A0) * (t - START) / (END - START)

    def pt(a, rad):
        t = math.radians(a)
        return cx + rad * math.sin(t), cy - rad * math.cos(t)

    def arc(a, b, rad):
        x1, y1 = pt(a, rad)
        x2, y2 = pt(b, rad)
        return f"M{x1:.2f} {y1:.2f}A{rad} {rad} 0 {1 if b - a > 180 else 0} 1 {x2:.2f} {y2:.2f}"

    an = ang(NOW)
    r = rng(5)
    s = [f'<svg width="{IW}" height="{IH}" viewBox="0 0 {IW} {IH}" aria-hidden="true" style="position:absolute;left:0;top:0;color:var(--ink)">']
    for a_, b_ in STRETCHES:              # one loop per nudge, rooted at its minute
        for t in nudge_times(a_, b_):
            a = ang(t) + (r() - .5) * 1.4
            length = 64 + 40 * r()
            width = 7 + 5 * r()
            d = R - 8 - length / 2
            s.append(f'<ellipse cx="{cx}" cy="{cy - d:.2f}" rx="{width / 2:.2f}" ry="{length / 2:.2f}" '
                     f'transform="rotate({a:.2f} {cx} {cy})" fill="none" stroke="currentColor" stroke-width="1.1"/>')
    s.append(f'<path d="{arc(A0, A1, R)}" fill="none" stroke="currentColor" stroke-opacity=".18"/>')
    s.append(f'<path d="{arc(A0, an, R)}" fill="none" stroke="currentColor" stroke-width="2"/>')
    s.append(f'<path d="{arc(an, A1, R)}" fill="none" stroke="currentColor" stroke-opacity=".55" stroke-width="1.5" stroke-dasharray="3 3"/>')
    for hh in range(int(START), int(END) + 1):
        x1, y1 = pt(ang(hh), R + 3)
        x2, y2 = pt(ang(hh), R + 10)
        s.append(f'<line x1="{x1:.2f}" y1="{y1:.2f}" x2="{x2:.2f}" y2="{y2:.2f}" stroke="currentColor" stroke-width="1.5"/>')
    s.append("</svg>")
    for hh in range(int(START), int(END) + 1):
        x, y = pt(ang(hh), R + 24)
        s.append(f'<span class="tk" style="left:{x:.1f}px;top:{y:.1f}px;transform:translate(-50%,-50%)">{hh:02d}</span>')
    sx, sy = pt(an, R)
    s.append(f'<span aria-hidden="true" style="position:absolute;left:{sx - 9:.1f}px;top:{sy - 9:.1f}px;width:18px;height:18px;background:var(--ink)"></span>')
    s.append(f'<span class="cp" style="position:absolute;left:{cx}px;top:{cy - 7}px;transform:translate(-50%,-50%);font-size:34px;line-height:1;font-weight:700;color:var(--carbon)">61</span>')
    s.append(f'<span class="cp" style="position:absolute;left:{cx}px;top:{cy + 19}px;transform:translate(-50%,-50%);font-size:12px;line-height:1;color:var(--sec)">loops</span>')
    s.append(f'''<div style="position:absolute;left:470px;top:34px;width:340px">
      <h1 class="cp" style="margin:0;font-size:24px;line-height:1.1;font-weight:700;color:var(--carbon)">Sixty-one Loops</h1>
      <p class="cp" style="margin:8px 0 0;font-size:14px;color:var(--carbon)">Cat, 2026</p>
      <p class="cp" style="margin:2px 0 0;font-size:14px;color:var(--sec)">Pointer on canary</p>
      <p class="hint" style="margin:14px 0 0;padding-top:12px;border-top:{THIN};font-size:13px;line-height:1.45">Drawn in three sittings while you were away: 9 loops at 11:02, 45 at 13:10 and 7 since 15:31. One loop for every nudge, and not a single click or key.</p>
      <div style="display:flex;align-items:center;justify-content:space-between;gap:12px;margin-top:16px;padding-top:14px;border-top:{THIN}">
        <div>
          <p class="cp" style="margin:0;font-size:15px;font-weight:700;color:var(--carbon)">Keeping your Mac awake</p>
          <p class="cp" style="margin:3px 0 0;font-size:13px;color:var(--sec)">Work ends in 2 h 15 min</p>
        </div>
        {STOP}
      </div>
    </div>''')
    floor = 380
    s.append(f'<span aria-hidden="true" style="position:absolute;left:0;right:0;top:{floor}px;border-top:1.5px solid var(--ink)"></span>')
    s.append(cat(470, floor - 48))
    s.append(bubble(530, floor - 22, 190, "It’s about absence."))
    return print_box("".join(s))


# ------------------------------------------------------------ G. Tally wall
def tally_svg(clusters):
    """Groups of five (four strokes and a strike), 2.5 pt ink, a little crooked."""
    r = rng(23)
    out = []
    for (x0, y0, count, per_row) in clusters:
        groups, singles = divmod(count, 5)
        units = [5] * groups + ([singles] if singles else [])
        for gi, n in enumerate(units):
            row, col = divmod(gi, per_row)
            gx, gy = x0 + col * 44, y0 + row * 44
            for k in range(min(n, 4) if n == 5 else n):
                tilt = (r() - .5) * 6
                length = 30 + (r() - .5) * 4
                bx = gx + k * 7
                dx = math.tan(math.radians(tilt)) * length
                out.append(f'<line x1="{bx:.1f}" y1="{gy + 30:.1f}" x2="{bx + dx:.1f}" y2="{gy + 30 - length:.1f}" '
                           f'stroke="currentColor" stroke-width="2.5" stroke-linecap="round"/>')
            if n == 5:
                out.append(f'<line x1="{gx - 5:.1f}" y1="{gy + 24 + r() * 2:.1f}" x2="{gx + 26:.1f}" y2="{gy + 5 + r() * 2:.1f}" '
                           f'stroke="currentColor" stroke-width="2.5" stroke-linecap="round"/>')
    return out


def pixel_rects(rows, x0, y0, cell=3):
    out = []
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch == "X":
                out.append(f'<rect x="{x0 + i * cell}" y="{y0 + j * cell}" width="{cell}" height="{cell}"/>')
    return out


def tally_board():
    floor = IH - 78
    s = [f'<svg width="{IW}" height="{IH}" viewBox="0 0 {IW} {IH}" aria-hidden="true" '
         f'style="position:absolute;left:0;top:0;color:var(--ink)">', '<g shape-rendering="crispEdges">']
    # the window, afternoon sun in its lower-right pane, a sill under it
    wx, wy, ww, wh = 30, 27, 120, 99
    s.append(f'<rect x="{wx}" y="{wy}" width="{ww}" height="{wh}" fill="none" stroke="currentColor" stroke-width="1.5"/>')
    s.append(f'<line x1="{wx + ww / 2}" y1="{wy}" x2="{wx + ww / 2}" y2="{wy + wh}" stroke="currentColor" stroke-width="1.5"/>')
    s.append(f'<line x1="{wx}" y1="{wy + wh / 2}" x2="{wx + ww}" y2="{wy + wh / 2}" stroke="currentColor" stroke-width="1.5"/>')
    s.append(f'<rect x="{wx - 9}" y="{wy + wh}" width="{ww + 18}" height="6" fill="currentColor"/>')
    s.append(f'<rect x="{wx + 84}" y="{wy + 66}" width="18" height="18" fill="currentColor"/>')
    # a square pixel clock at 15:45: minute hand to the 9, hour hand past the 3
    kx, ky = 393, 36
    s.append(f'<rect x="{kx}" y="{ky}" width="54" height="54" fill="none" stroke="currentColor" stroke-width="1.5"/>')
    s.append(f'<g fill="currentColor">')
    s += pixel_rects(["X", "X"], kx + 25.5, ky + 4)          # 12
    s += pixel_rects(["X", "X"], kx + 25.5, ky + 44)         # 6
    s += pixel_rects(["XX"], kx + 4, ky + 25.5)              # 9
    s += pixel_rects(["XX"], kx + 44, ky + 25.5)             # 3
    s += pixel_rects(["XXXXXXX"], kx + 9, ky + 25.5)         # minute hand, to the 9
    s += pixel_rects(["XX..", "..XX"], kx + 28.5, ky + 25.5)  # hour hand, past the 3
    s.append(f'<rect x="{kx + 24}" y="{ky + 24}" width="6" height="6"/>')
    s.append("</g></g>")
    # tallies, in time order: 9, then 45 in two rows, then 7 so far
    s.append('<g>')
    s += tally_svg([(52, 212, 9, 5), (176, 168, 45, 5), (446, 212, 7, 5)])
    s.append("</g></svg>")
    caps = [(52, "9 nudges", "11:02–11:20"), (176, "45 nudges", "13:10–14:40"), (446, "7 so far", "15:31–now")]
    for x, big, small in caps:
        s.append(f'<div style="position:absolute;left:{x - 4}px;top:256px">'
                 f'<p class="cp" style="margin:0;font-size:14px;font-weight:700;color:var(--carbon)">{big}</p>'
                 f'<p class="cp" style="margin:2px 0 0;font-size:11px;color:var(--sec)">{small}</p></div>')
    s.append(f'<div style="position:absolute;right:24px;top:24px;display:flex;flex-direction:column;align-items:flex-end;gap:12px">'
             f'<div>{status(align="right")}</div>{STOP}</div>')
    s.append(f'<span aria-hidden="true" style="position:absolute;left:0;right:0;top:{floor}px;border-top:1.5px solid var(--ink)"></span>')
    # the companion at 2x: a deliberate exception to the 3 pt pixel, for this one wall
    s.append(cat(600, floor - 96, size=96))
    s.append(bubble(708, floor - 22, IW - 708 - 12, "Counting on you."))
    s.append(f'<p class="cp" style="position:absolute;left:30px;top:{floor + 26}px;margin:0;font-size:15px;color:var(--carbon)">'
             f'61 nudges today, 0 clicks, 0 keys.</p>')
    return print_box("".join(s))


# ----------------------------------------------------------- H. Comic strip
STRIP_CSS = """.draw{stroke-dasharray:24;stroke-dashoffset:24;animation:draw 2.4s steps(8,end) infinite}
@keyframes draw{0%{stroke-dashoffset:24}30%,100%{stroke-dashoffset:0}}
.flake{animation:flake 3.6s steps(6,end) infinite}
@keyframes flake{0%{transform:translateY(-4px);opacity:0}20%,70%{opacity:1}100%{transform:translateY(8px);opacity:0}}
.petal{animation:petal 3.8s steps(6,end) infinite}
@keyframes petal{0%{transform:translate(5px,-4px);opacity:0}20%,70%{opacity:1}100%{transform:translate(-7px,8px);opacity:0}}
.fly{animation:fly 1.1s steps(2,end) infinite}
@keyframes fly{0%,100%{transform:translateY(0)}50%{transform:translateY(-3px)}}
.leaf{animation:leaf 4.2s steps(7,end) infinite}
@keyframes leaf{0%{transform:translate(0,-4px);opacity:0}20%{opacity:1}50%{transform:translate(5px,2px)}80%{opacity:1}100%{transform:translate(-3px,9px);opacity:0}}
@media (prefers-reduced-motion:reduce){.draw{animation:none;stroke-dashoffset:0}.flake,.petal,.fly,.leaf{animation:none}}"""

# The day's light on the paper: a pale morning, the canary ply itself, a richer
# midday and a honey afternoon (navy 10.7:1 or more, Carbon Copy 6.2:1 or more).
GROUNDS = ["#F8F0C2", "#F6E9A0", "#F5E28C", "#F2D778"]
FLAKE_L = ["X.X.X", ".XXX.", "XXXXX", ".XXX.", "X.X.X"]
FLAKE_S = [".X.", "XXX", ".X."]
BLOSSOM = [".XXX.", "XXXXX", "XX.XX", "XXXXX", ".XXX."]
PETAL = ["XX.", "XXX", ".XX"]
TULIP = ["X.X.X", "XXXXX", ".XXX.", "..X..", "..X.."]
BUTTERFLY = ["XX...XX", "XXX.XXX", ".XXXXX.", "XXX.XXX", "XX...XX"]
BIRD = ["X...X", ".X.X.", "..X.."]
LEAF_L = ["..XXX", ".XXXX", "XXXX.", ".XX..", "X...."]
LEAF_S = [".XX", "XXX", "X.."]
SPROUT = ["X.X", ".X.", ".X."]
FALLEN = ["XX..", ".XXX"]

# What the paper wears through the year: shapes in the air (the live frame
# moves them with its class) and, for some seasons, a few things on the ground.
SEASONS = {
    "winter": dict(cls="flake", air=[FLAKE_L] * 3 + [FLAKE_S] * 4, ground=None),
    "spring": dict(cls="petal", air=[PETAL] * 4, ground=TULIP, branch=True),
    "summer": dict(cls="fly", air=[BUTTERFLY] * 3 + [BIRD] * 3, ground=None),
    "autumn": dict(cls="leaf", air=[LEAF_L] * 3 + [LEAF_S] * 3, ground=FALLEN),
}


def wall_tally(total, new_from, live=False, x0=14, y0=100, per_row=6, pitch=26, row_pitch=28, length=20, sp=4.5):
    """One running tally on the wall, the same strokes in every frame: marks
    from earlier stretches print at 38% ink, this frame's batch in full ink.
    In the live frame the newest stroke draws itself, again and again."""
    r = rng(31)
    out = []
    for m in range(total):
        tilt, jitter = (r() - .5) * 6, (r() - .5) * 2
        g, pos = divmod(m, 5)
        row, col = divmod(g, per_row)
        gx, gy = x0 + col * pitch, y0 + row * row_pitch
        if pos < 4:
            x = gx + pos * sp
            L = length + jitter
            dx = math.tan(math.radians(tilt)) * L
            x1, y1, x2, y2 = x + dx, gy, x, gy + L
        else:
            x1, y1, x2, y2 = gx - 3, gy + 15 + jitter, gx + 17, gy + 4 + jitter
        attrs = ""
        if m < new_from:
            attrs = ' stroke-opacity=".38"'
        elif live and m == total - 1:
            attrs = ' class="draw"'
        out.append(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="currentColor" '
                   f'stroke-width="2" stroke-linecap="round"{attrs}/>')
    return out


def season_air(season, seed, busy, live=False, iw=198, sky=200):
    """Pixel shapes printed in the ink at 34%, like a knitted pattern, kept
    clear of the tally, the time box and the bubble. In the live frame they
    move, one after another; in the past frames they hold still."""
    spec = SEASONS[season]
    r = rng(seed)
    placed, out = [], []
    for k, rows in enumerate(spec["air"]):
        w, h = len(rows[0]) * 3, len(rows) * 3
        for _ in range(400):
            x = 6 + (iw - 12 - w) * r()
            y = 8 + (sky - 8 - h) * r()
            box = (x - 5, y - 5, x + w + 5, y + h + 5)
            if any(not (box[2] <= a or box[0] >= c or box[3] <= b or box[1] >= d) for a, b, c, d in busy + placed):
                continue
            placed.append(box)
            cls = f' class="{spec["cls"]}" style="animation-delay:-{k * .5:.1f}s"' if live else ""
            out.append(f'<g{cls} fill="currentColor" fill-opacity=".34" shape-rendering="crispEdges">'
                       + "".join(pixel_rects(rows, snap(x), snap(y))) + "</g>")
            break
    return out


def bresenham(a, b):
    """The cells of a pixel line from cell a to cell b."""
    (x0, y0), (x1, y1) = a, b
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
    err, cells = dx + dy, []
    while True:
        cells.append((x0, y0))
        if (x0, y0) == (x1, y1):
            return cells
        e2 = 2 * err
        if e2 >= dy:
            err += dy
            x0 += sx
        if e2 <= dx:
            err += dx
            y0 += sy


def spring_branch():
    """A blossoming branch that reaches into the frame from the top-right
    corner, like a woodblock print: the wood at 60% ink, the flowers at 40%.
    The same branch in every frame. Returns its art and the box it fills."""
    wood = set()
    for a, b in (((66, 1), (34, 15)), ((66, 2), (54, 7)), ((56, 6), (50, 1)), ((46, 10), (42, 16)), ((62, 3), (60, 9))):
        wood.update(bresenham(a, b))
    flowers = []
    for cx, cy in ((34, 15), (50, 1), (42, 16), (60, 10), (55, 5)):
        flowers += pixel_rects(BLOSSOM, (cx - 2) * 3, (cy - 2) * 3)
    return (['<g fill="currentColor" fill-opacity=".6" shape-rendering="crispEdges">'
             + "".join(f'<rect x="{x * 3}" y="{y * 3}" width="3" height="3"/>' for x, y in sorted(wood)) + "</g>",
             '<g fill="currentColor" fill-opacity=".4" shape-rendering="crispEdges">' + "".join(flowers) + "</g>"],
            (92, 0, 198, 62))


def season_ground(season, gtop, xs=(90, 138, 172)):
    """Sprouts in spring, fallen leaves in autumn: a few on the ground line,
    to the right of the cat, under the bubble."""
    rows = SEASONS[season]["ground"]
    if not rows:
        return []
    h = len(rows) * 3
    return ['<g fill="currentColor" fill-opacity=".45" shape-rendering="crispEdges">'
            + "".join("".join(pixel_rects(rows, x, gtop - h)) for x in xs) + "</g>"]


def comic_panel(time_label, line, live, total, new_from, caption, ground, seed, season="winter", w=201, h=332):
    """One frame of the same wall: a fixed camera, so only time moves. The
    paper warms through the day and the cat's tally grows."""
    iw, ih = w - 3, h - 3
    floor = 46
    gtop = ih - floor
    box = f'background:var(--ink);color:{ground}' if live else f'background:{ground};color:var(--carbon)'
    x0, y0 = 13, 64
    groups = (total + 4) // 5
    busy = [(0, 0, 18 + len(time_label) * 7.8 + 6, 40),        # the time box
            (66, 200, iw, gtop - 18), (6, gtop - 52, 64, gtop)]  # the bubble, the cat
    if total:
        busy.append((x0 - 5, y0 - 4, x0 + (min(groups, 6) - 1) * 26 + 22, y0 + ((groups + 5) // 6) * 28))
    back = []
    if SEASONS[season].get("branch"):
        back, reach = spring_branch()
        busy.append(reach)
    art = (back + season_air(season, seed, busy, live=live) + season_ground(season, gtop)
           + (wall_tally(total, new_from, live=live, x0=x0, y0=y0) if total else []))
    return "".join([
        f'<div style="position:relative;width:{w}px;height:{h}px;box-sizing:border-box;flex:none;background:{ground};'
        f'border:1.5px solid var(--ink);overflow:hidden">',
        f'<svg width="{iw}" height="{ih}" viewBox="0 0 {iw} {ih}" aria-hidden="true" style="position:absolute;left:0;top:0;color:var(--ink)">'
        + "".join(art) + "</svg>",
        f'<span class="cp" style="position:absolute;left:10px;top:10px;padding:3px 7px 2px;border:1.5px solid var(--ink);'
        f'font-size:13px;line-height:1.2;font-weight:700;{box}">{time_label}</span>',
        f'<span aria-hidden="true" style="position:absolute;left:0;right:0;bottom:0;height:{floor - 1.5}px;border-top:1.5px solid var(--ink)"></span>',
        cat(12, gtop - 48, still=not live),
        bubble(72, gtop - 22, iw - 72 - 8, line, box_h=ih),
        f'<span class="cp" style="position:absolute;left:12px;top:{gtop + 16}px;font-size:12px;line-height:1;'
        f'color:var(--carbon);white-space:nowrap">{caption}</span>',
        "</div>"])


def strip_board(season="winter"):
    # time box, line, live, marks on the wall, marks from earlier frames, floor caption, paper, seed
    panels = [("09:00", "Clocked in.", False, 0, 0, "No nudges yet", GROUNDS[0], 3),
              ("11:02", "Out? I’ll<br>keep count.", False, 9, 0, "+9 nudges", GROUNDS[1], 7),
              ("13:10", "Long lunch.", False, 54, 9, "+45 nudges", GROUNDS[2], 13),
              ("15:31–now", "Here we go<br>again.", True, 61, 54, "+7 so far, 61 today", GROUNDS[3], 17)]
    strip = "".join(comic_panel(*spec, season=season) for spec in panels)
    return f'''<div role="group" aria-label="Today in four frames, {season}" style="display:flex;gap:12px">{strip}</div>
  <div style="display:flex;align-items:center;justify-content:space-between;gap:24px;margin-top:20px">
    <div>{status()}</div>
    {STOP}
  </div>'''


# ------------------------------------------------------------------ boards
def option(title, inner, css=""):
    body = f'<div style="padding:20px 20px 0">{inner}</div>'
    return page(title, window("Overview", PLY["white"], body), lang="en", extra_css=EXTRA + "\n" + MORE + ("\n" + css if css else ""),
                sprites=SPR, w=880, h=520)


BOARDS = {
    "OverviewTrace.dc.html": ("E. Pen trace", lambda: option("Overview option E: Pen trace", trace_board())),
    "OverviewLoops.dc.html": ("F. Sixty-one loops", lambda: option("Overview option F: Sixty-one loops", loops_board())),
    "OverviewTally.dc.html": ("G. Tally wall", lambda: option("Overview option G: Tally wall", tally_board())),
    "OverviewStrip.dc.html": ("H. Comic strip, winter", lambda: option("Overview option H: Comic strip", strip_board(), STRIP_CSS)),
    "OverviewStripSpring.dc.html": ("H. Comic strip, spring", lambda: option("Overview option H: Comic strip, spring", strip_board("spring"), STRIP_CSS)),
    "OverviewStripSummer.dc.html": ("H. Comic strip, summer", lambda: option("Overview option H: Comic strip, summer", strip_board("summer"), STRIP_CSS)),
    "OverviewStripAutumn.dc.html": ("H. Comic strip, autumn", lambda: option("Overview option H: Comic strip, autumn", strip_board("autumn"), STRIP_CSS)),
}

if __name__ == "__main__":
    for name, (_, make) in BOARDS.items():
        write(name, make())
        print(name, "->", preview(name).name)
