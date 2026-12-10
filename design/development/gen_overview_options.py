#!/usr/bin/env python3
"""Overview options: four other ways to lay out Settings > Overview, drawn on
the shared kit for the canvas page "Overview options", plus the built page
for comparison.

Every option shows the same moment: 15:45 on a 09:00-18:00 workday, away
since 15:31, last nudge 44 s ago, 61 nudges so far today (one every 2 min
while away).

  python3 gen_overview_options.py            # write the boards and previews
"""
import math
import re
from pathlib import Path

from kit import BLOBS, PLY, icon, page, write
from gen_settings import EXTRA, scene, window

HERE = Path(__file__).resolve().parent
START, END, NOW = 9.0, 18.0, 15.75
P = (NOW - START) / (END - START)
AWAY = [(11 + 2 / 60, 11 + 20 / 60), (13 + 10 / 60, 14 + 40 / 60), (15 + 31 / 60, NOW)]
THIN = "1px solid color-mix(in srgb,var(--ink) 38%,transparent)"
DASH = "repeating-linear-gradient(90deg,color-mix(in srgb,var(--ink) 55%,transparent) 0 3px,transparent 3px 6px)"
BUILT_OVERVIEW = "1584c1c9441cce44f77c236face6f770"  # the shipped Overview, as on Built.dc.html
SPR = ["cat-busy"]

MORE = """.h1{margin:0;font-family:"Courier Prime","Courier New",monospace;font-size:30px;line-height:1.1;font-weight:700;color:var(--carbon)}
.det{margin:7px 0 0;font-family:"Courier Prime","Courier New",monospace;font-size:16px;line-height:1.2;color:var(--sec)}
.hatch{display:inline-block;flex:none;background:repeating-linear-gradient(90deg,var(--ink) 0 1.5px,transparent 1.5px 3px)}
.tk{position:absolute;transform:translateX(-50%);font-family:"Courier Prime","Courier New",monospace;font-size:11px;line-height:1;color:var(--sec);white-space:nowrap}"""


def snap(v):
    """Scene parts sit on the 3 pt pixel cell."""
    return int(round(v / 3.0)) * 3


def head():
    return f'''<div style="display:flex;align-items:flex-start;justify-content:space-between;gap:24px">
    <div>
      <h1 class="h1">Keeping your Mac awake</h1>
      <p class="det">Work ends in 2 h 15 min</p>
    </div>
    <div style="display:flex;flex-direction:column;align-items:flex-end;gap:7px;padding-top:1px">
      <button type="button" class="btn on">{icon("pause", 13, 2)}Stop</button>
      <span class="hint">or ⌘J in the panel</span>
    </div>
  </div>'''


def pills(width=72):
    return "".join(f'<button type="button" class="pill" style="flex:none;width:{width}px" aria-pressed="false">{lab}</button>'
                   for lab in ("30 min", "1 h", "2 h", "4 h"))


def or_field():
    return ('<label class="field" style="width:96px;margin-left:6px"><span class="lb" style="font-size:11px">Or</span>'
            '<input aria-label="Stop after a custom time" placeholder="45m" '
            'style="width:52px;border:0;background:transparent;font:inherit;color:inherit;padding:0"></label>')


def fact(ic, label, value, style=""):
    return (f'<div class="f" style="{style}"><span class="lb">{ic}{label}</span>'
            f'<span class="v" style="margin-left:auto">{value}</span></div>')


HATCH_ICON = '<span class="hatch" style="width:12px;height:9px" aria-hidden="true"></span>'
HINT = "Then it pauses until your next workday."


# ------------------------------------------------------------ A. Day line
def day_print(w=808, h=214, quip="Wiggling with purpose…"):
    """The scene drawn to time: the sky is today, the sun and the companion
    stand at now, and the ground carries the workday with every stretch the
    pointer was nudged hatched onto it."""
    iw, ih = w - 3, h - 3
    ground = 46
    gtop = ih - ground
    x0, x1 = 24, iw - 24

    def X(t):
        return x0 + (x1 - x0) * (t - START) / (END - START)

    nx = X(NOW)
    ly = gtop + 18
    sy = gtop - 14 - (gtop - 44) * math.sin(math.pi * P)
    out = [f'<div role="img" aria-label="Today from 09:00 to 18:00: away three times and nudged while away; now 15:45" '
           f'style="position:relative;width:{w}px;height:{h}px;box-sizing:border-box;flex:none;background:{PLY["canary"]};'
           f'border:1.5px solid var(--ink);overflow:hidden">',
           f'<span style="position:absolute;left:{snap(nx - 9)}px;top:{snap(sy)}px;width:18px;height:18px;background:var(--ink)"></span>',
           f'<span style="position:absolute;left:0;right:0;bottom:0;height:{ground - 1.5}px;border-top:1.5px solid var(--ink)"></span>',
           f'<span style="position:absolute;left:{x0}px;top:{ly}px;width:{nx - x0:.1f}px;height:2px;background:var(--ink)"></span>',
           f'<span style="position:absolute;left:{nx:.1f}px;top:{ly + .25}px;width:{x1 - nx:.1f}px;height:1.5px;background:{DASH}"></span>']
    for a, b in AWAY:
        out.append(f'<span class="hatch" style="position:absolute;left:{X(a):.1f}px;top:{ly - 9}px;width:{X(b) - X(a):.1f}px;height:9px"></span>')
    out.append(f'<span style="position:absolute;left:{nx - 3:.1f}px;top:{ly - 2}px;width:6px;height:6px;background:var(--ink)"></span>')
    for hh in range(int(START), int(END) + 1):
        out.append(f'<span class="tk" style="left:{X(hh):.1f}px;top:{ly + 10}px">{hh:02d}</span>')
    cx = snap(nx - 24)
    bl = cx + 60
    out.append(f'<span class="sp cat-busy" style="position:absolute;left:{cx}px;bottom:{ground}px;width:48px;height:48px"></span>')
    out.append(f'<p class="bub v" style="position:absolute;left:{bl}px;bottom:{ground + 22}px;width:{iw - bl - 14}px;'
               f'box-sizing:border-box;margin:0;white-space:normal;line-height:1.3">{quip}</p>')
    out.append("</div>")
    return "".join(out)


def day_line():
    return f'''<div style="padding:26px 36px 0">
  {head()}
  <div style="margin-top:22px">{day_print()}</div>
  <div style="display:grid;grid-template-columns:300px minmax(0,1fr);gap:48px;margin-top:18px">
    <div>
      {fact(icon("nudge"), "Last nudge", "44 sec ago")}
      {fact(HATCH_ICON, "Nudges today", "61")}
    </div>
    <div>
      <span class="lb">{icon("timer")}Stop after</span>
      <div style="display:flex;align-items:center;gap:8px;margin-top:10px">{pills()}{or_field()}</div>
      <p class="hint" style="margin:8px 0 0">{HINT}</p>
    </div>
  </div>
</div>'''


# ------------------------------------------------------- B. The cat reports
def speech_print(w=808, h=296):
    """The companion says the status itself: the headline lives in its bubble,
    the aside follows as a P.S., and the strip under it reads as the day."""
    iw, ih = w - 3, h - 3
    ground = 46
    gtop = ih - ground
    x0, x1 = 24, iw - 24
    nx = x0 + (x1 - x0) * P
    sy = gtop - 14 - (gtop - 44) * math.sin(math.pi * P)
    cx = 48
    ty = gtop + 17
    return f'''<div style="position:relative;width:{w}px;height:{h}px;box-sizing:border-box;flex:none;background:{PLY["canary"]};border:1.5px solid var(--ink);overflow:hidden">
    <span aria-hidden="true" style="position:absolute;left:{snap(nx - 9)}px;top:{snap(sy)}px;width:18px;height:18px;background:var(--ink)"></span>
    <span aria-hidden="true" style="position:absolute;left:0;right:0;bottom:0;height:{ground - 1.5}px;border-top:1.5px solid var(--ink)"></span>
    <span class="tk" style="left:{x0 + 16}px;top:{ty}px">09:00</span>
    <span class="tk" style="left:{nx:.1f}px;top:{ty}px;color:var(--carbon);font-weight:700">15:45</span>
    <span class="tk" style="left:{x1 - 16}px;top:{ty}px">18:00</span>
    <span class="sp cat-busy" aria-hidden="true" style="position:absolute;left:{cx}px;bottom:{ground}px;width:48px;height:48px"></span>
    <div class="bub" style="position:absolute;left:{cx + 60}px;bottom:{ground + 22}px;width:444px;box-sizing:border-box;padding:12px 18px 13px 22px">
      <h1 class="h1">Keeping your Mac awake</h1>
      <p class="det">Work ends in 2 h 15 min</p>
      <p class="v" style="margin:10px 0 0;white-space:normal;line-height:1.3">P.S. Adding a slide about slides…</p>
    </div>
  </div>'''


def speech():
    return f'''<div style="padding:26px 36px 0">
  {speech_print()}
  <div style="display:flex;align-items:center;gap:12px;margin-top:20px">
    <button type="button" class="btn on">{icon("pause", 13, 2)}Stop</button>
    <span class="hint">or ⌘J in the panel</span>
    {fact(icon("nudge"), "Last nudge", "44 sec ago", "margin-left:auto;width:300px")}
  </div>
  <div style="display:flex;align-items:center;gap:8px;margin-top:16px">
    <span class="lb" style="width:112px">{icon("timer")}Stop after</span>
    {pills()}{or_field()}
    <span class="hint" style="flex:1;margin-left:10px">{HINT}</span>
  </div>
</div>'''


# ---------------------------------------------------------- C. Today's log
LOG = [("15:31–now", "Away. 7 nudges so far."),
       ("13:10–14:40", "Away. 45 nudges."),
       ("11:02–11:20", "Away. 9 nudges."),
       ("09:00", "Workday started.")]


def log_board(scene_h=288):
    rows = "".join(f'''<li style="display:grid;grid-template-columns:104px minmax(0,1fr);gap:12px;align-items:baseline;padding:9px 0 8px;border-bottom:{THIN}">
        <span class="v" style="color:var(--sec)">{t}</span><span class="v" style="white-space:normal">{e}</span></li>''' for t, e in LOG)
    return f'''<div style="padding:26px 36px 0">
  {head()}
  <div style="display:grid;grid-template-columns:minmax(0,1fr) 300px;gap:40px;margin-top:22px">
    <div>
      {fact(icon("nudge"), "Last nudge", "44 sec ago", "padding-top:0")}
      <ol aria-label="Today, newest first" style="list-style:none;margin:0;padding:0">{rows}</ol>
      {fact(icon("clock"), "Today", "61 nudges, 0 clicks", "border-bottom:0")}
      <div style="margin-top:16px">
        <span class="lb">{icon("timer")}Stop after</span>
        <div style="display:flex;align-items:center;gap:8px;margin-top:10px">{pills(64)}{or_field()}</div>
        <p class="hint" style="margin:8px 0 0">{HINT}</p>
      </div>
    </div>
    {scene(300, scene_h, progress=P, quip="Writing reports nobody reads…", cat_x=20)}
  </div>
</div>'''


# ---------------------------------------------------------- D. Plain sheet
def plain_board():
    pct = P * 100
    rule = f'''<div role="img" aria-label="Workday 09:00 to 18:00; now 15:45" style="position:relative;height:46px;margin-top:40px">
    <span class="v" style="position:absolute;left:calc({pct:g}% - 19px);top:0;font-size:12px;font-weight:700">15:45</span>
    <span style="position:absolute;left:0;width:{pct:g}%;top:22px;height:2px;background:var(--ink)"></span>
    <span style="position:absolute;left:{pct:g}%;right:0;top:22.25px;height:1.5px;background:{DASH}"></span>
    <span style="position:absolute;left:calc({pct:g}% - 3px);top:20px;width:6px;height:6px;background:var(--ink)"></span>
    <span class="v" style="position:absolute;left:0;top:33px;font-size:12px;color:var(--sec)">09:00</span>
    <span class="v" style="position:absolute;right:0;top:33px;font-size:12px;color:var(--sec)">18:00</span>
  </div>'''
    return f'''<div style="position:relative;height:464px;box-sizing:border-box;padding:26px 36px 0">
  {head()}
  {rule}
  <div style="display:grid;grid-template-columns:repeat(2, minmax(0, 1fr));gap:48px;margin-top:28px">
    {fact(icon("nudge"), "Last nudge", "44 sec ago")}
    {fact(icon("clock"), "Next workday", "Thu 09:00")}
  </div>
  <div style="display:flex;align-items:center;gap:8px;margin-top:32px">
    <span class="lb" style="width:112px">{icon("timer")}Stop after</span>
    {pills()}{or_field()}
  </div>
  <p class="hint" style="margin:8px 0 0 120px">{HINT}</p>
  <div style="position:absolute;left:36px;right:36px;bottom:40px;border-bottom:{THIN}" aria-hidden="true">
    <div style="display:flex;align-items:flex-end;gap:12px">
      <span class="sp cat-busy" style="width:48px;height:48px"></span>
      <p class="bub v" style="margin:0 0 16px;white-space:normal;line-height:1.3">Keeping the dot green…</p>
    </div>
  </div>
</div>'''


# ------------------------------------------------------------------ boards
def built_board():
    body = (f'<img src="/_blob/{BUILT_OVERVIEW}" alt="Settings, Overview as built in SwiftUI" width="880" height="520" '
            f'style="display:block;width:880px;height:520px;border-radius:12px">')
    return page("Overview as built", body, lang="en", w=880, h=520)


def option(title, inner):
    return page(title, window("Overview", PLY["white"], inner), lang="en", extra_css=EXTRA + "\n" + MORE, sprites=SPR, w=880, h=520)


BOARDS = {
    "OverviewNow.dc.html": ("Overview now, as built", built_board),
    "OverviewDayLine.dc.html": ("A. Day line", lambda: option("Overview option A: Day line", day_line())),
    "OverviewSpeech.dc.html": ("B. The cat reports", lambda: option("Overview option B: The cat reports", speech())),
    "OverviewLog.dc.html": ("C. Today’s log", lambda: option("Overview option C: Today’s log", log_board())),
    "OverviewPlain.dc.html": ("D. Plain sheet", lambda: option("Overview option D: Plain sheet", plain_board())),
}


def preview(name):
    """A plain-browser copy for local screenshots (see build_preview.py)."""
    src = (HERE / "canvas" / "project" / name).read_text()
    src = src.replace('<script src="./support.js"></script>', "")
    inv = {v: k for k, v in BLOBS.items()}
    special = {BUILT_OVERVIEW: "../../../docs/assets/settings-overview.png"}
    src = re.sub(r"/_blob/([0-9a-f]{32})", lambda m: special.get(m.group(1)) or f"../sheets/{inv[m.group(1)]}.svg", src)
    out = HERE / "preview" / name.replace(".dc.html", ".html")
    out.write_text(src)
    return out


if __name__ == "__main__":
    for name, (_, make) in BOARDS.items():
        write(name, make())
        print(name, "->", preview(name).relative_to(HERE))
