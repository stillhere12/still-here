"""Shared pieces for the Still Here canvas artboards: tokens, helmet CSS,
icons and the menu bar panel, so every board draws the same system.

The boards are written as static markup (no {{holes}}) wherever they do
not need to react, so they also render in a plain browser for checks.
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
BLOBS = json.loads((HERE / "blobs.json").read_text())
SHEETS = json.loads((HERE / "sheets.json").read_text())

INKS = {"Red": "#8A1C32", "Blue": "#1F45A8", "Violet": "#583BA0", "Green": "#14573F", "Black": "#26262B"}
PLY = {"pink": "#F5CBD3", "white": "#F9F9F6", "canary": "#F6E9A0"}
CARBON = "#20243A"
SEC = "#4D4859"

THEMES = {
    # ground of the panel, ink, typed text, secondary text
    "light": {"ply": PLY["pink"], "ink": INKS["Red"], "carbon": CARBON, "sec": SEC},
    "carbon": {"ply": "#1D1E24", "ink": "#F2B9C5", "carbon": "#ECEAEE", "sec": "#B7A9B1"},
}

FONTS = (
    '<link rel="preconnect" href="https://fonts.googleapis.com">\n'
    '<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin="">\n'
    '<link href="https://fonts.googleapis.com/css2?family=Archivo:wdth,wght@62..125,100..900'
    '&amp;family=Courier+Prime:ital,wght@0,400;0,700;1,400&amp;display=swap" rel="stylesheet">'
)

BASE_CSS = """body{margin:0}
.ar{font-family:"Archivo",system-ui,sans-serif}.cp{font-family:"Courier Prime","Courier New",monospace}.sf{font-family:-apple-system,BlinkMacSystemFont,system-ui,sans-serif}
.lb{font-family:"Archivo",system-ui,sans-serif;font-weight:700;font-stretch:75%;font-size:11px;line-height:1;letter-spacing:.1em;text-transform:uppercase;color:var(--ink);display:inline-flex;align-items:center;gap:5px;white-space:nowrap}
.v{font-family:"Courier Prime","Courier New",monospace;font-size:13px;line-height:1.25;color:var(--carbon);white-space:nowrap}
.f{display:flex;align-items:center;gap:8px;padding:7px 0 6px;border-bottom:1px solid color-mix(in srgb,var(--ink) 38%,transparent)}
.sw{position:relative;flex:none;width:34px;height:20px;padding:0;border-radius:10px;border:1.5px solid var(--ink);background:transparent}
.sw .k{position:absolute;top:2px;left:2px;width:13px;height:13px;border-radius:50%;background:var(--ink)}.sw.on{background:var(--ink)}.sw.on .k{left:15px;background:var(--ply)}
.pill{flex:1;height:26px;border-radius:13px;border:1.5px solid var(--ink);background:transparent;color:var(--ink);font-family:"Archivo",system-ui,sans-serif;font-weight:700;font-stretch:75%;font-size:12px;letter-spacing:.06em;text-transform:uppercase;padding:0 10px;white-space:nowrap}
.pill.on{background:var(--ink);color:var(--ply)}.pill.hv{background:color-mix(in srgb,var(--ink) 11%,transparent)}
.mrow{display:flex;justify-content:space-between;align-items:center;width:100%;height:24px;padding:0 8px;border:0;border-radius:6px;background:transparent;font:13px/1 -apple-system,BlinkMacSystemFont,system-ui,sans-serif;color:var(--carbon);text-align:left}
.mrow.hv{background:color-mix(in srgb,var(--ink) 12%,transparent)}
.sp{display:block;flex:none;background-repeat:no-repeat;background-size:auto 100%;image-rendering:pixelated;animation:sp 1.6s steps(8,jump-none) infinite}
.bub{position:relative;background:#F9F9F6;border:1.5px solid var(--ink);border-radius:10px;padding:7px 10px 8px}
.bub::before{content:"";position:absolute;left:-6.5px;bottom:11px;width:10px;height:10px;background:inherit;border-left:1.5px solid var(--ink);border-bottom:1.5px solid var(--ink);transform:rotate(45deg)}
@keyframes sp{from{background-position:0 0}to{background-position:100% 0}}
@media (prefers-reduced-motion:reduce){.sp,.bub{animation:none}}"""


def sprite_css(names):
    """url() rules for the sheets a board uses (they don't count toward the helmet budget)."""
    out = []
    for n in names:
        meta = SHEETS[n.replace("-tpl", "")]
        rule = f".{n}{{background-image:url(/_blob/{BLOBS[n]})"
        frames, secs = meta["frames"], meta["seconds"]
        if secs != 1.6:
            rule += f";animation-duration:{secs:g}s"
        if frames != 8:
            rule += f";animation-timing-function:steps({frames},jump-none)"
        out.append(rule + "}")
    return "\n".join(out)


def helmet(extra_css="", sprites=()):
    css = BASE_CSS
    if extra_css:
        css += "\n" + extra_css.strip()
    if sprites:
        css += "\n" + sprite_css(sprites)
    return f"<helmet>\n{FONTS}\n<style>\n{css}\n</style>\n</helmet>"


def page(title, body, lang="en", extra_css="", sprites=(), props=None, w=1440, h=900):
    props = dict(props or {})
    props["$preview"] = {"width": w, "height": h}
    return f"""<!doctype html>
<html lang="{lang}">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
{helmet(extra_css, sprites)}
{body}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{json.dumps(props, ensure_ascii=False)}'>
class Component extends DCLogic {{
  renderVals() {{
    return {{}};
  }}
}}
</script>
</body>
</html>
"""


ICONS = {
    "away": '<path d="M6.5 2.5h6v11h-6"></path><path d="M9.5 8H2.5M4.8 5.7 2.5 8l2.3 2.3"></path>',
    "desk": '<circle cx="8" cy="5" r="2.4"></circle><path d="M3.2 13.5c.6-2.8 2.5-4.2 4.8-4.2s4.2 1.4 4.8 4.2"></path>',
    "nudge": '<path d="M4 2.5l8.5 5-3.9 1.3-1.6 3.7z"></path>',
    "clock": '<circle cx="8" cy="8" r="6.2"></circle><path d="M8 4.6V8l2.4 1.6"></path>',
    "alert": '<circle cx="8" cy="8" r="6.2"></circle><path d="M8 4.6v4.2M8 11.2v.1"></path>',
    "check": '<circle cx="8" cy="8" r="6.2"></circle><path d="M5.3 8.2l1.9 1.9 3.6-3.8"></path>',
    "overview": '<path d="M2.5 7.2 8 2.8l5.5 4.4v6.3h-11z"></path><path d="M6.4 13.5V10h3.2v3.5"></path>',
    "schedule": '<rect x="2.5" y="3.5" width="11" height="10" rx="1"></rect><path d="M2.5 6.8h11M5.5 2v3M10.5 2v3"></path>',
    "appearance": '<path d="M8 2.5a5.5 5.5 0 1 0 0 11c.9 0 1.3-.6 1.1-1.3-.3-1 .3-1.7 1.3-1.7h1.4c1 0 1.7-.8 1.7-1.8A6.2 6.2 0 0 0 8 2.5z"></path><circle cx="5.2" cy="7" r=".6"></circle><circle cx="8" cy="5.2" r=".6"></circle><circle cx="10.8" cy="7" r=".6"></circle>',
    "play": '<path d="M5 3.5v9l7-4.5z"></path>',
    "pause": '<path d="M5.5 3.5v9M10.5 3.5v9"></path>',
    "timer": '<circle cx="8" cy="9" r="5.2"></circle><path d="M8 9V6.4M6.4 1.8h3.2"></path>',
    "power": '<path d="M8 2.5v5"></path><path d="M4.6 4.8a5 5 0 1 0 6.8 0"></path>',
    "repeat": '<path d="M3 7a4 4 0 0 1 4-4h5M10.5 1.5 12.5 3l-2 1.5"></path><path d="M13 9a4 4 0 0 1-4 4H4M5.5 14.5 3.5 13l2-1.5"></path>',
    "lock": '<rect x="3.5" y="7" width="9" height="6.5" rx="1"></rect><path d="M5.5 7V5a2.5 2.5 0 0 1 5 0v2"></path>',
    "cursor": '<path d="M4 2.5l8.5 5-3.9 1.3-1.6 3.7z"></path>',
    "hand": '<path d="M5.5 8.5V4a1 1 0 0 1 2 0v3.5M7.5 7V3a1 1 0 0 1 2 0v4M9.5 7.2V4a1 1 0 0 1 2 0v5.3c0 2.3-1.6 4.2-3.9 4.2-1.6 0-2.6-.8-3.4-2.1L2.8 9a1 1 0 0 1 1.6-1.1l1.1 1.2"></path>',
}


def icon(name, size=12, sw=1.6):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 16 16" fill="none" stroke="currentColor" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">{ICONS[name]}</svg>')


def theme_vars(theme="light", ink=None):
    t = dict(THEMES[theme])
    if ink:
        t["ink"] = ink
    return f'--ink:{t["ink"]};--ply:{t["ply"]};--carbon:{t["carbon"]};--sec:{t["sec"]}'


def today_rule(progress):
    pct = f"{progress:g}%"
    return f'''<div style="display:flex;align-items:center;gap:8px;margin-top:11px" aria-label="Workday, {progress:g} percent, 10:00 to 18:00">
          <span class="v" style="font-size:11px">10:00</span>
          <div style="position:relative;flex:1;height:8px" aria-hidden="true">
            <div style="position:absolute;left:0;right:0;top:3px;border-top:1px dashed color-mix(in srgb,var(--ink) 55%,transparent)"></div>
            <div style="position:absolute;left:0;width:{pct};top:3px;height:2px;background:var(--ink)"></div>
            <div style="position:absolute;left:calc({pct} - 3px);top:1px;width:6px;height:6px;background:var(--ink)"></div>
          </div>
          <span class="v" style="font-size:11px">18:00</span>
        </div>'''


def panel(s, theme="light", shadow=True, ink=None):
    """The 300 pt menu bar panel for one state.

    s keys: on, stamp, title, detail, you, you_icon, nudge, every, progress (or None),
    quip, companion, timer (None or the lit preset label), access (None|'needed'|'granted'),
    hover (None|'settings'|'pill:1 h')
    """
    comp = s.get("companion", "cat")
    loop = "busy" if s.get("on", True) else "rest"
    hover = s.get("hover")
    shadow_css = ";box-shadow:0 18px 40px rgba(0,0,0,.22),0 2px 8px rgba(0,0,0,.14)" if shadow else ""
    if theme == "carbon":
        shadow_css = ";box-shadow:0 18px 40px rgba(0,0,0,.5),0 0 0 1px rgba(255,255,255,.06)"
    sw = '<button type="button" class="sw on" role="switch" aria-checked="true" aria-label="Keep your Mac awake"><span class="k"></span></button>' if s.get("on", True) else \
         '<button type="button" class="sw" role="switch" aria-checked="false" aria-label="Keep your Mac awake"><span class="k"></span></button>'
    access = ""
    if s.get("access") == "needed":
        access = f'''<div style="margin-top:10px;padding:9px 10px 10px;border:1.5px solid var(--ink);display:flex;flex-direction:column;gap:7px">
          <span class="lb">{icon("alert")}Action needed</span>
          <span class="sf" style="font-size:12px;line-height:1.35;color:var(--carbon)">Still Here needs Accessibility access to nudge the pointer.</span>
          <button type="button" class="pill on" style="flex:none;height:28px">Allow access…</button>
        </div>'''
    elif s.get("access") == "granted":
        access = f'''<div style="margin-top:10px;padding:8px 10px;border:1.5px solid var(--ink);display:flex;align-items:center;gap:8px">
          <span class="lb">{icon("check")}Access granted</span>
          <span class="sf" style="font-size:12px;color:var(--carbon);margin-left:auto">Ready to nudge.</span>
        </div>'''
    rule = today_rule(s["progress"]) if s.get("progress") is not None else ""
    stop = ""
    if s.get("on", True) and s.get("stop", True):
        pills = []
        for lab in ("30 min", "1 h", "2 h", "4 h"):
            cls = "pill"
            if s.get("timer") == lab:
                cls += " on"
            elif hover == f"pill:{lab}":
                cls += " hv"
            pressed = "true" if s.get("timer") == lab else "false"
            pills.append(f'<button type="button" class="{cls}" aria-pressed="{pressed}">{lab}</button>')
        cancel = ('<button type="button" class="sf" style="border:0;background:transparent;padding:0;font-size:12px;'
                  'color:var(--ink);text-decoration:underline;text-underline-offset:2px">Cancel timer</button>') if s.get("timer") else ""
        stop = f'''<div style="margin:0 8px;padding:8px 6px 2px;border-top:1px solid color-mix(in srgb,var(--ink) 38%,transparent)">
        <div style="display:flex;align-items:center;justify-content:space-between;height:14px"><span class="lb">Stop after</span>{cancel}</div>
        <div style="display:flex;gap:6px;margin-top:8px">{"".join(pills)}</div>
      </div>'''
    srow = "mrow hv" if hover == "settings" else "mrow"
    return f'''<div style="{theme_vars(theme, ink)};width:300px;flex:none;background:var(--ply);border-radius:12px;padding:6px 0;color:var(--ink);font-family:'Archivo',system-ui,sans-serif{shadow_css}">
      <div style="height:40px;padding:0 14px;display:flex;align-items:center;justify-content:space-between">
        <span style="font-weight:900;font-stretch:62%;font-size:17px;letter-spacing:.02em">STILL HERE</span>
        {sw}
      </div>
      <div lang="en" style="margin:0 8px;padding:10px 6px 8px;border-top:1px solid color-mix(in srgb,var(--ink) 38%,transparent)">
        <span class="cp" style="display:block;margin-top:2px;font-size:16px;line-height:1.2;font-weight:700;color:var(--carbon)">{s["title"]}</span>
        <span class="cp" style="display:block;margin-top:3px;font-size:13px;line-height:1.2;color:var(--sec)">{s["detail"]}</span>
        {access}
        <div style="margin-top:8px">
          <div class="f"><span class="lb">{icon("nudge")}Last nudge</span><span class="v" style="margin-left:auto">{s["nudge"]}</span></div>
        </div>
        {rule}
        <div style="display:flex;align-items:flex-end;gap:12px;margin-top:12px">
          <span class="sp {comp}-{loop}" style="width:48px;height:48px" aria-hidden="true"></span>
          <p class="bub v" style="margin:0 0 16px;white-space:normal;line-height:1.3">{s["quip"]}</p>
        </div>
      </div>
      {stop}
      <div style="margin:10px 14px 4px;border-top:1px solid color-mix(in srgb,var(--ink) 38%,transparent)"></div>
      <div lang="en" style="padding:0 6px;display:flex;flex-direction:column">
        <button type="button" class="{srow}"><span>Settings…</span><span style="color:var(--sec)">⌘,</span></button>
        <button type="button" class="mrow"><span>Quit Still Here</span><span style="color:var(--sec)">⌘Q</span></button>
      </div>
    </div>'''


STATES = {
    "away": dict(on=True, stamp="On duty", title="Keeping your Mac awake", detail="Work ends in 2 h 15 min",
                 you="Away for 12 min", nudge="40 sec ago", progress=57, quip="Adding a slide about slides…"),
    "desk": dict(on=True, stamp="On duty", title="Keeping your Mac awake", detail="Work ends in 2 h 15 min",
                 you="At your desk", you_icon="desk", nudge="1 h ago", progress=57, quip="Witnessing real work…"),
    "timer": dict(on=True, stamp="On duty", title="Keeping your Mac awake", detail="Stops in 58 min",
                  you="Away for 4 min", nudge="1 min ago", progress=57, quip="Working to a hard stop…", timer="1 h"),
    "endofday": dict(on=True, stamp="On duty", title="Keeping your Mac awake", detail="Work ends in 24 min",
                     you="Away for 31 min", nudge="1 min ago", progress=95, quip="Wrapping up the wrap-up…"),
    "paused": dict(on=False, stamp="Out of office", title="Paused until Wed 10:00", detail="Resumes when your workday starts",
                   you="At your desk", you_icon="desk", nudge="2 h ago", progress=None, quip="Synergy postponed."),
    "off": dict(on=False, stamp="Off duty", title="Your Mac can sleep", detail="Start whenever duty calls",
                you="At your desk", you_icon="desk", nudge="Nothing to report", progress=None, quip="Your dot, your call."),
    "access": dict(on=True, stamp="On duty", title="Keeping your Mac awake", detail="Work ends in 2 h 15 min",
                   you="At your desk", you_icon="desk", nudge="Nothing to report", progress=57, quip="Standing by, looking alert…",
                   access="needed", stop=False),
    "granted": dict(on=True, stamp="On duty", title="Keeping your Mac awake", detail="Work ends in 2 h 15 min",
                    you="At your desk", you_icon="desk", nudge="Nothing to report", progress=57, quip="Standing by, looking alert…",
                    access="granted"),
}


def write(name, html):
    p = HERE / "canvas" / "project" / name
    p.write_text(html)
    return p
