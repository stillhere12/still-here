#!/usr/bin/env python3
"""The Settings window boards: Overview, Schedule, Schedule (per day),
Appearance and the first launch, all on the shared kit."""
import math
from kit import INKS, PLY, BLOBS, icon, page, write, today_rule

INK = INKS["Red"]

EXTRA = """.win{position:relative;box-sizing:border-box;border-radius:12px;overflow:hidden;color:var(--ink);font-family:"Archivo",system-ui,sans-serif;box-shadow:inset 0 0 0 1px rgba(0,0,0,.1)}
.tab{display:inline-flex;align-items:center;gap:6px;height:30px;padding:0 14px;border-radius:15px;color:var(--ink);text-decoration:none;font-weight:700;font-stretch:75%;font-size:12.5px;letter-spacing:.08em;text-transform:uppercase}
.tab.on{background:var(--ink);color:var(--ply)}
.btn{display:inline-flex;align-items:center;justify-content:center;gap:7px;height:32px;padding:0 16px;border-radius:16px;border:1.5px solid var(--ink);background:transparent;color:var(--ink);font-family:"Archivo",system-ui,sans-serif;font-weight:700;font-stretch:75%;font-size:12.5px;letter-spacing:.08em;text-transform:uppercase;white-space:nowrap}
.btn.on{background:var(--ink);color:var(--ply)}
.hint{font:12.5px/1.4 -apple-system,BlinkMacSystemFont,system-ui,sans-serif;color:var(--sec)}
.field{display:inline-flex;align-items:center;gap:6px;height:28px;padding:0 4px;border:0;border-bottom:1.5px solid var(--ink);background:transparent;font-family:"Courier Prime",monospace;font-size:15px;color:var(--carbon)}
.day{display:flex;flex-direction:column;align-items:center;justify-content:center;width:48px;height:40px;border:1.5px solid var(--ink);background:transparent;color:var(--ink);font-family:"Archivo",system-ui,sans-serif;font-weight:700;font-stretch:75%;font-size:12px;letter-spacing:.08em;text-transform:uppercase}
.day.on{background:var(--ink);color:var(--ply)}
.row{display:flex;align-items:center;gap:16px;padding:12px 0;border-bottom:1px solid color-mix(in srgb,var(--ink) 38%,transparent)}
.cell{display:flex;flex-direction:column;align-items:center;gap:8px;padding:14px 4px 10px;border-right:1px solid color-mix(in srgb,var(--ink) 38%,transparent);background:transparent;color:var(--ink);font-family:"Archivo",system-ui,sans-serif;font-weight:700;font-stretch:75%;font-size:11px;letter-spacing:.08em;text-transform:uppercase}
.cell.on{background:var(--ink);color:var(--ply)}
.err{display:flex;align-items:center;gap:6px;font:12.5px/1.3 -apple-system,BlinkMacSystemFont,system-ui,sans-serif;color:var(--ink)}"""

LIGHTS = ('<div style="display:flex;gap:8px" aria-hidden="true"><span style="width:12px;height:12px;border-radius:50%;background:#FF5F57"></span>'
          '<span style="width:12px;height:12px;border-radius:50%;background:#FEBC2E"></span>'
          '<span style="width:12px;height:12px;border-radius:50%;background:#28C840"></span></div>')

TABS = [("Overview", "overview", "Overview.dc.html"), ("Schedule", "schedule", "Schedule.dc.html"),
        ("Appearance", "appearance", "Appearance.dc.html")]


def window(active, ply, inner, w=880, h=520):
    tabs = []
    for label, ic, href in TABS:
        on = label == active
        cur = ' aria-current="page"' if on else ""
        tabs.append(f'<a href="{href}" class="tab{" on" if on else ""}"{cur}>{icon(ic, 14)}{label}</a>')
    return f'''<div class="win" style="--ink:{INK};--ply:{ply};--carbon:#20243A;--sec:#4D4859;width:{w}px;height:{h}px;background:var(--ply)">
  <div style="height:56px;margin:0 20px;display:flex;align-items:center;gap:24px;border-bottom:1px solid color-mix(in srgb,var(--ink) 38%,transparent)">
    {LIGHTS}
    <span style="font-weight:900;font-stretch:62%;font-size:18px;letter-spacing:.02em">STILL HERE</span>
    <nav aria-label="Settings sections" style="display:flex;gap:4px">{"".join(tabs)}</nav>
  </div>
  {inner}
</div>'''


def scene(w, h, progress=0.57, night=False, comp="cat", loop="busy", quip=None, cat_x=34, bubble_w=None):
    """The companion's corner: a two-colour print whose sky follows the workday."""
    ground = 46
    gtop = h - ground
    sky = INK if night else PLY["canary"]
    parts = [f'<div style="position:relative;width:{w}px;height:{h}px;flex:none;background:{sky};border:1.5px solid var(--ink);overflow:hidden" aria-hidden="true">']
    if night:
        parts.append(f'<span style="position:absolute;left:{int(w*0.18)}px;top:{int(gtop*0.22)}px;width:15px;height:15px;background:#F5CBD3"></span>')
        parts.append(f'<span style="position:absolute;left:{int(w*0.18)+6}px;top:{int(gtop*0.22)-3}px;width:12px;height:12px;background:{INK}"></span>')
        for fx, fy in ((.42, .16), (.6, .34), (.76, .12), (.88, .4), (.34, .5), (.93, .2)):
            parts.append(f'<span style="position:absolute;left:{int(w*fx)}px;top:{int(gtop*fy)}px;width:3px;height:3px;background:#F5CBD3"></span>')
    else:
        x = 12 + (w - 30) * progress
        y = gtop - 14 - (gtop - 44) * math.sin(math.pi * progress)
        parts.append(f'<span style="position:absolute;left:{x:.0f}px;top:{y:.0f}px;width:18px;height:18px;background:var(--ink)"></span>')
    gfill = "#F5CBD3" if night else PLY["canary"]
    parts.append(f'<span style="position:absolute;left:0;right:0;bottom:0;height:{ground - 1.5}px;border-top:1.5px solid {"#F5CBD3" if night else "var(--ink)"};background:{gfill}"></span>')
    parts.append(f'<span class="sp {comp}-{loop}" style="position:absolute;left:{cat_x}px;bottom:{ground}px;width:48px;height:48px"></span>')
    if quip:
        bw = bubble_w or (w - cat_x - 48 - 34)
        parts.append(f'<p class="bub v" style="position:absolute;left:{cat_x + 60}px;bottom:{ground + 22}px;width:{bw}px;box-sizing:border-box;margin:0;white-space:normal;line-height:1.3">{quip}</p>')
    parts.append("</div>")
    return "".join(parts)


def stop_after(hint="Then it pauses until your next workday.", lit=None):
    pills = "".join(f'<button type="button" class="pill{" on" if lab == lit else ""}" style="flex:none;width:72px" aria-pressed="{"true" if lab == lit else "false"}">{lab}</button>'
                    for lab in ("30 min", "1 h", "2 h", "4 h"))
    return f'''<div style="margin-top:26px">
      <span class="lb">{icon("timer")}Stop after</span>
      <div style="display:flex;align-items:center;gap:8px;margin-top:10px">{pills}
        <label class="field" style="width:96px;margin-left:6px"><span class="lb" style="font-size:11px">Or</span><input aria-label="Stop after a custom time" placeholder="45m" style="width:52px;border:0;background:transparent;font:inherit;color:inherit;padding:0"></label>
      </div>
      <p class="hint" style="margin:8px 0 0">{hint}</p>
    </div>'''


# ---------------------------------------------------------------- Overview
overview_inner = f'''<div style="display:grid;grid-template-columns:minmax(0,1fr) 300px;gap:40px;padding:30px 36px 0">
  <div>
    <h1 class="cp" style="margin:0;font-size:30px;line-height:1.1;font-weight:700;color:var(--carbon)">Keeping your Mac awake</h1>
    <p class="cp" style="margin:7px 0 0;font-size:16px;color:var(--sec)">Work ends in 2 h 15 min</p>
    <div style="display:flex;align-items:center;gap:12px;margin-top:18px">
      <button type="button" class="btn on">{icon("pause", 13, 2)}Stop</button>
      <span class="hint">or ⌘J from anywhere</span>
    </div>
    <div class="f" style="margin-top:22px"><span class="lb">{icon("nudge")}Last nudge</span><span class="v" style="margin-left:auto">40 sec ago</span></div>
    {today_rule(57)}
    {stop_after()}
  </div>
  {scene(300, 384, quip="Adding a slide about slides…")}
</div>'''

# ---------------------------------------------------------------- Schedule
DAYS = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]


def week_grid(hours, today=1, flag=None):
    """Seven rows on a 24-hour scale, work hours as ink bars, now as a hairline."""
    rows = []
    for i, d in enumerate(DAYS):
        h = hours[i]
        bar = ""
        if h:
            s, e = h
            if e > s:
                bar = f'<span style="position:absolute;top:5px;bottom:5px;left:{s / 24 * 100:.2f}%;width:{(e - s) / 24 * 100:.2f}%;background:var(--ink)"></span>'
            else:
                bar = (f'<span style="position:absolute;top:5px;bottom:5px;left:{e / 24 * 100:.2f}%;width:{(s - e) / 24 * 100:.2f}%;'
                       'border:1.5px dashed var(--ink)"></span>')
        label = f'<span class="lb" style="width:34px;{"text-decoration:underline;text-underline-offset:3px" if i == today else ""}">{d}</span>'
        now = '<span style="position:absolute;top:0;bottom:0;left:60.6%;width:1.5px;background:var(--carbon)"></span>' if i == today else ""
        off = '<span class="v" style="position:absolute;left:4px;top:3px;font-size:11px;color:var(--sec)">off</span>' if not h else ""
        rows.append(f'<div style="display:flex;align-items:center;gap:10px;height:28px"><span style="display:flex">{label}</span>'
                    f'<span style="position:relative;flex:1;height:28px;border-bottom:1px solid color-mix(in srgb,var(--ink) 30%,transparent);'
                    f'background:repeating-linear-gradient(90deg,color-mix(in srgb,var(--ink) 22%,transparent) 0 1px,transparent 1px calc(100% / 24))">{bar}{off}{now}</span></div>')
    scale = "".join(f'<span style="position:absolute;left:{t / 24 * 100:.2f}%;transform:translateX(-50%)">{t:02d}</span>' for t in (0, 6, 12, 18, 24))
    return f'''<div style="display:flex;flex-direction:column">
      {"".join(rows)}
      <div style="display:flex;gap:10px;margin-top:6px"><span style="width:34px"></span><span class="v" style="position:relative;flex:1;height:14px;font-size:11px;color:var(--sec)">{scale}</span></div>
    </div>'''


def days_row(on):
    return "".join(f'<button type="button" class="day{" on" if d in on else ""}" aria-pressed="{"true" if d in on else "false"}">{d}</button>' for d in DAYS)


def switch(on=True, label=""):
    cls = "sw on" if on else "sw"
    return f'<button type="button" class="{cls}" role="switch" aria-checked="{"true" if on else "false"}" aria-label="{label}"><span class="k"></span></button>'


def schedule_inner(per_day=False):
    weekdays = ["Mon", "Tue", "Wed", "Thu", "Fri"]
    if per_day:
        hours = [(10, 18), (10, 18), (10, 18), (18, 10), (10, 16), None, None]
        left_hours = f'''<div class="row" style="padding-top:10px"><span class="lb" style="width:108px">{icon("repeat")}Same hours</span><span class="hint" style="flex:1">Every day the same</span>{switch(False, "Same hours every day")}</div>
        {"".join(per_day_row(d, h) for d, h in zip(weekdays, hours[:5]))}'''
    else:
        hours = [(10, 18)] * 5 + [None, None]
        left_hours = f'''<div class="row" style="padding-top:10px"><span class="lb" style="width:108px">{icon("repeat")}Same hours</span><span class="hint" style="flex:1">Every day the same</span>{switch(True, "Same hours every day")}</div>
        <div class="row" style="gap:12px"><span class="lb" style="width:108px">Hours</span>
          <label class="field"><span class="lb" style="font-size:11px">From</span><input aria-label="Start time" value="10:00" style="width:52px;border:0;background:transparent;font:inherit;color:inherit;padding:0"></label>
          <label class="field"><span class="lb" style="font-size:11px">To</span><input aria-label="End time" value="18:00" style="width:52px;border:0;background:transparent;font:inherit;color:inherit;padding:0"></label>
        </div>'''
    return f'''<div style="padding:22px 36px 0">
  <div style="display:grid;grid-template-columns:minmax(0,1fr) 336px;gap:40px;align-items:start">
    <div>
      <div class="row" style="padding-top:0"><span class="lb" style="width:108px">{icon("schedule")}Work hours</span><span class="hint" style="flex:1">Starts and stops by itself on these days.</span>{switch(True, "Work hours")}</div>
      <div class="row" style="gap:6px;border-bottom:0;padding-bottom:4px"><span class="lb" style="width:110px">Days</span>{days_row(weekdays)}</div>
      {left_hours}
    </div>
    <figure style="margin:0">
      <figcaption class="lb" style="margin-bottom:10px">This week</figcaption>
      {week_grid(hours, today=1)}
    </figure>
  </div>
  <div style="margin-top:22px;border-top:1px solid color-mix(in srgb,var(--ink) 38%,transparent);padding-top:14px">
    <div class="row" style="padding-top:0;gap:8px"><span class="lb" style="width:110px">{icon("nudge")}Nudge every</span>
      {"".join(f'<button type="button" class="pill{" on" if l == "2 min" else ""}" style="flex:none;width:72px" aria-pressed="{"true" if l == "2 min" else "false"}">{l}</button>' for l in ("30 s", "1 min", "2 min", "5 min"))}
      <label class="field" style="width:96px;margin-left:6px"><span class="lb" style="font-size:11px">Or</span><input aria-label="Custom interval" placeholder="90s" style="width:52px;border:0;background:transparent;font:inherit;color:inherit;padding:0"></label>
      <span class="hint" style="margin-left:auto;width:190px">Only while you’re away. It never clicks or types.</span>
    </div>
    <div class="row" style="border-bottom:0"><span class="lb" style="width:110px">{icon("power")}Open at login</span><span class="hint" style="flex:1">Comes back after a restart.</span>{switch(True, "Open at login")}</div>
  </div>
</div>'''


def per_day_row(d, h):
    s, e = h
    bad = e <= s
    err = f'<p class="err" style="margin:0 0 0 122px;padding-bottom:8px">{icon("alert", 13)}Ends before it starts, so it never runs.</p>' if bad else ""
    return f'''<div style="border-bottom:1px solid color-mix(in srgb,var(--ink) 38%,transparent)">
      <div style="display:flex;align-items:center;gap:12px;padding:8px 0">
        <span class="lb" style="width:110px">{d}</span>
        <label class="field" style="{"border-bottom-style:dashed" if bad else ""}"><span class="lb" style="font-size:11px">From</span><input aria-label="{d} start" value="{s:02d}:00" style="width:52px;border:0;background:transparent;font:inherit;color:inherit;padding:0"></label>
        <label class="field" style="{"border-bottom-style:dashed" if bad else ""}"><span class="lb" style="font-size:11px">To</span><input aria-label="{d} end" value="{e:02d}:00" style="width:52px;border:0;background:transparent;font:inherit;color:inherit;padding:0"></label>
      </div>{err}
    </div>'''


# ---------------------------------------------------------------- Appearance
COMPANIONS = ["cat", "ghost", "frog", "bunny", "owl", "duck", "hamster", "sprout", "palm", "mug", "dot"]
INK_ORDER = [("Red", "#8A1C32"), ("Blue", "#1F45A8"), ("Violet", "#583BA0"), ("Green", "#14573F"), ("Black", "#26262B")]


def appearance_inner():
    cells = []
    for i, c in enumerate(COMPANIONS):
        on = c == "cat"
        loop = "busy" if on else "rest"
        last = "border-right:0;" if i == len(COMPANIONS) - 1 else ""
        cells.append(f'<button type="button" class="cell{" on" if on else ""}" style="{last}" aria-pressed="{"true" if on else "false"}">'
                     f'<span class="sp {c}-{loop}" style="width:48px;height:48px" aria-hidden="true"></span>{c.capitalize()}</button>')
    swatches = []
    for name, hexv in INK_ORDER:
        on = name == "Red"
        ring = f"box-shadow:0 0 0 2px var(--ply),0 0 0 3.5px {hexv};" if on else ""
        swatches.append(f'<button type="button" aria-pressed="{"true" if on else "false"}" style="display:flex;flex-direction:column;align-items:center;gap:7px;border:0;background:transparent;padding:0;font-family:Archivo,system-ui,sans-serif;font-weight:{"800" if on else "600"};font-stretch:75%;font-size:11px;letter-spacing:.08em;text-transform:uppercase;color:var(--ink)">'
                        f'<span style="width:30px;height:30px;border-radius:50%;background:{hexv};{ring}"></span>{name}</button>')
    return f'''<div style="padding:24px 36px 0">
  <span class="lb">Companion</span>
  <div role="group" aria-label="Companion" style="display:grid;grid-template-columns:repeat(11, minmax(0, 1fr));margin-top:10px;border:1.5px solid var(--ink)">{"".join(cells)}</div>
  <div style="display:grid;grid-template-columns:minmax(0,1fr) 300px;gap:40px;margin-top:26px">
    <div style="display:flex;gap:16px">
      <figure style="margin:0;display:flex;flex-direction:column;gap:8px">
        {scene(228, 200, progress=0.4, quip="Looking busy on your behalf…", cat_x=20, bubble_w=136)}
        <figcaption class="lb">At work</figcaption>
      </figure>
      <figure style="margin:0;display:flex;flex-direction:column;gap:8px">
        {scene(228, 200, night=True, loop="rest", quip="Nap privileges granted.", cat_x=20, bubble_w=136)}
        <figcaption class="lb">Off the clock</figcaption>
      </figure>
    </div>
    <div>
      <span class="lb">Ink</span>
      <div role="group" aria-label="Ink" style="display:flex;justify-content:space-between;margin-top:12px">{"".join(swatches)}</div>
      <p class="hint" style="margin:12px 0 0">One ink prints every label, rule and switch.</p>
      <div style="display:flex;align-items:center;gap:12px;margin-top:22px;padding-top:16px;border-top:1px solid color-mix(in srgb,var(--ink) 38%,transparent)">
        <img src="/_blob/{BLOBS["app-icon"]}" alt="" width="44" height="44" style="flex:none">
        <div style="flex:1"><span class="cp" style="display:block;font-weight:700;font-size:14px;color:var(--carbon)">Still Here 0.6</span>
          <span class="hint" style="display:block;margin-top:2px">Status: green. Whereabouts: TBD.</span></div>
        <button type="button" class="btn">Quit</button>
      </div>
    </div>
  </div>
</div>'''


# ---------------------------------------------------------------- First launch
def welcome_inner():
    steps = [
        ("1", "Allow Accessibility", "Still Here moves the pointer by a pixel while you’re away. It never clicks or types. macOS asks first; then switch Still Here on in the list.", '<button type="button" class="btn on">' + icon("hand", 13) + 'Allow access…</button>'),
        ("2", "Check your hours", "Mon–Fri, 9:00–18:00. It starts and stops by itself.", '<a href="Schedule.dc.html" class="btn" style="text-decoration:none">Change…</a>'),
        ("3", "Pick a companion", "Cat, for now. Ten more wait in Appearance.", '<a href="Appearance.dc.html" class="btn" style="text-decoration:none">Choose…</a>'),
    ]
    rows = "".join(f'''<li style="display:grid;grid-template-columns:34px minmax(0,1fr) auto;gap:14px;align-items:start;padding:14px 0;border-bottom:1px solid color-mix(in srgb,var(--ink) 38%,transparent)">
        <span class="cp" style="font-size:22px;font-weight:700;line-height:1;color:var(--ink)">{n}</span>
        <span><span class="lb" style="font-size:12px">{t}</span><span class="hint" style="display:block;margin-top:5px">{d}</span></span>
        {b}
      </li>''' for n, t, d, b in steps)
    return f'''<div style="display:grid;grid-template-columns:minmax(0,1fr) 300px;gap:40px;padding:30px 36px 0">
  <div>
    <h1 class="cp" style="margin:0;font-size:30px;line-height:1.1;font-weight:700;color:var(--carbon)">Before you step away</h1>
    <p class="cp" style="margin:7px 0 0;font-size:16px;color:var(--sec)">Three things, about a minute.</p>
    <ol style="list-style:none;margin:16px 0 0;padding:0;border-top:1px solid color-mix(in srgb,var(--ink) 38%,transparent)">{rows}</ol>
  </div>
  {scene(300, 384, progress=0.2, quip="I’ll be here. Technically.")}
</div>'''


SPR = ["cat-busy", "cat-rest"]
ALL_SPR = [f"{c}-{l}" for c in COMPANIONS for l in ("busy", "rest")]

boards = {
    "Overview.dc.html": ("Settings, Overview", window("Overview", PLY["white"], overview_inner), 880, 520, SPR),
    "Schedule.dc.html": ("Settings, Schedule", window("Schedule", PLY["canary"], schedule_inner(), h=520), 880, 520, SPR),
    "SchedulePerDay.dc.html": ("Settings, Schedule per day", window("Schedule", PLY["canary"], schedule_inner(per_day=True), h=620), 880, 620, SPR),
    "Appearance.dc.html": ("Settings, Appearance", window("Appearance", PLY["pink"], appearance_inner(), h=520), 880, 520, ALL_SPR),
    "Welcome.dc.html": ("First launch", window("Overview", PLY["white"], welcome_inner()), 880, 520, SPR),
}
if __name__ == "__main__":
    import sys
    want = sys.argv[1:] or list(boards)
    for name in want:
        title, body, w, h, spr = boards[name]
        write(name, page(title, body, lang="en", extra_css=EXTRA, sprites=spr, w=w, h=h))
        print(name)
