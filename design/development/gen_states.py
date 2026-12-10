#!/usr/bin/env python3
"""PanelStates.dc.html: the panel in each of its eight states."""
from kit import STATES, panel, page, write

CAPTIONS = [
    ("away", "On, you’re away", "The main state: status, the day’s rule and the companion’s line."),
    ("desk", "On, you’re at your desk", "The pointer stays put; the lines come from the at-the-desk pool."),
    ("timer", "Stop after is running", "The chosen pill fills in, with Cancel timer beside it."),
    ("endofday", "The last half hour", "The day’s rule is nearly full; end-of-day lines."),
    ("paused", "Paused until the workday", "Evenings and weekends: the companion naps, no timers."),
    ("off", "Turned off", "The switch is empty and the companion dozes."),
    ("access", "Access needed", "One Action needed block with one button; timers wait."),
    ("granted", "Access granted", "The confirmation holds for 2.4 s, then folds away."),
]

cells = []
for key, cap, sub in CAPTIONS:
    cells.append(f'''<figure style="margin:0;display:flex;flex-direction:column;gap:18px;align-items:flex-start">
      {panel(STATES[key])}
      <figcaption style="width:300px">
        <span style="display:block;font-weight:800;font-stretch:75%;font-size:17px;line-height:1.15;color:var(--ink)">{cap}</span>
        <span style="display:block;margin-top:5px;font-size:14px;line-height:1.35;color:#4D4859">{sub}</span>
      </figcaption>
    </figure>''')

body = f'''<div style="--ink:#8A1C32;width:1440px;height:1300px;box-sizing:border-box;padding:64px 64px 0;background:#F9F9F6;color:#20243A;font-family:'Archivo',system-ui,sans-serif">
  <div style="display:flex;align-items:flex-end;justify-content:space-between;gap:48px;padding-bottom:28px;border-bottom:1px solid color-mix(in srgb,var(--ink) 38%,transparent)">
    <h2 style="margin:0;font-weight:900;font-stretch:62%;font-size:64px;line-height:.9;color:var(--ink)">Eight states of the panel</h2>
    <p style="margin:0;width:520px;font-size:17px;line-height:1.45">The panel changes in place: rows never jump, only the values and what the companion says. Its length depends on whether timers and access are needed.</p>
  </div>
  <div style="display:grid;grid-template-columns:repeat(4, minmax(0, 1fr));gap:48px 56px;margin-top:44px;align-items:start">
    {"".join(cells)}
  </div>
</div>'''

sprites = ["cat-busy", "cat-rest"]
write("PanelStates.dc.html", page("Still Here panel states", body, lang="en", sprites=sprites, w=1440, h=1300))
print("ok")
