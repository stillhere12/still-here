#!/usr/bin/env python3
"""Idea, System and Handoff boards."""
from kit import PLY, INKS, page, write, icon, today_rule
import gen_settings as gs

THIN = "1px solid color-mix(in srgb,var(--ink) 38%,transparent)"
INK = INKS["Red"]
ROOT = f"--ink:{INK};--ply:{PLY['white']};--carbon:#20243A;--sec:#4D4859"
H2 = "margin:0;font-weight:900;font-stretch:62%;line-height:.9;color:var(--ink)"
H3 = "margin:0;font-weight:900;font-stretch:62%;font-size:34px;line-height:1;color:var(--ink)"
P = "margin:0;font-family:-apple-system,BlinkMacSystemFont,system-ui,sans-serif;font-size:15px;line-height:1.5;color:#4D4859"

EXTRA = gs.EXTRA + """
.sw.fx{outline:2px solid var(--ink);outline-offset:2px}.pill.fx{outline:2px solid var(--ink);outline-offset:2px}
.t{width:100%;border-collapse:separate;border-spacing:0;overflow:clip;font-family:-apple-system,BlinkMacSystemFont,system-ui,sans-serif;font-size:13px;color:#20243A}
.t th,.t td{text-align:left;vertical-align:middle;padding:9px 12px 9px 0;border-bottom:1px solid color-mix(in srgb,var(--ink) 30%,transparent)}
.t thead th{font-family:"Archivo",system-ui,sans-serif;font-weight:700;font-stretch:75%;font-size:11px;letter-spacing:.1em;text-transform:uppercase;color:var(--ink);border-bottom:1px solid var(--ink)}
.t tbody tr:last-child th,.t tbody tr:last-child td{border-bottom:0}
.t code{font-family:"Courier Prime",monospace;font-size:13px;color:#20243A}"""


def chip(hexv, size=16, ring=False):
    r = "box-shadow:0 0 0 1px rgba(0,0,0,.12);" if ring else ""
    return f'<span style="display:inline-block;width:{size}px;height:{size}px;border-radius:50%;vertical-align:-3px;background:{hexv};{r}"></span>'


# ---------------------------------------------------------------- Idea
def idea():
    pills = "".join(f'<button type="button" class="pill{" on" if l == "1 h" else ""}" style="flex:none;width:64px">{l}</button>' for l in ("30 min", "1 h", "2 h", "4 h"))
    tabs = "".join(f'<span class="tab{" on" if t == "Overview" else ""}">{icon(i, 14)}{t}</span>' for t, i in (("Overview", "overview"), ("Schedule", "schedule")))
    plies = "".join(f'<span style="display:flex;flex-direction:column;gap:6px;width:96px"><span style="height:56px;background:{c};box-shadow:inset 0 0 0 1px rgba(0,0,0,.12)"></span><span class="lb" style="font-size:11px">{n}</span></span>'
                    for n, c in (("Overview", PLY["white"]), ("Schedule", PLY["canary"]), ("Panel", PLY["pink"])))
    rows = [
        ("A strip with the wordmark", "The panel and the window open on the name, set like a masthead, with the controls on the same line.",
         f'<div style="display:flex;align-items:center;gap:18px;padding:10px 14px;background:{PLY["white"]}"><span style="font-weight:900;font-stretch:62%;font-size:18px;letter-spacing:.02em;white-space:nowrap">STILL HERE</span><div style="display:flex;gap:4px">{tabs}</div></div>'),
        ("Pill choices, the chosen one solid", "Tabs, timers and intervals are pills. Only the one that is on fills with ink.",
         f'<div style="display:flex;gap:6px;padding:12px 14px;background:{PLY["pink"]}">{pills}</div>'),
        ("A fact is an icon, a label, a value", "Small line icon, printed caps label, typed value on the right, one thin rule under it.",
         f'<div style="padding:4px 14px 8px;background:{PLY["pink"]};width:300px;box-sizing:border-box"><div class="f"><span class="lb">{icon("nudge")}Last nudge</span><span class="v" style="margin-left:auto">40 sec ago</span></div></div>'),
        ("The ground follows what is shown", "Each section prints on its own paper, so you know where you are before you read.",
         f'<div style="display:flex;gap:10px">{plies}</div>'),
    ]
    rows_html = "".join(f'''<div style="display:grid;grid-template-columns:240px minmax(0,1fr);gap:28px;align-items:center;padding:20px 0;border-bottom:{THIN}">
        <div><span style="display:block;font-weight:800;font-stretch:75%;font-size:19px;line-height:1.15;color:var(--ink)">{t}</span><p style="{P};margin-top:6px;font-size:13.5px">{d}</p></div>
        <div>{demo}</div>
      </div>''' for t, d, demo in rows)
    body = f'''<div style="{ROOT};width:1440px;height:900px;box-sizing:border-box;padding:64px;background:{PLY["canary"]};color:#20243A;font-family:'Archivo',system-ui,sans-serif">
  <div style="display:grid;grid-template-columns:560px minmax(0,1fr);gap:72px;height:100%">
    <div style="display:flex;flex-direction:column">
      <h2 style="{H2};font-size:92px">Still Here covers for you</h2>
      <p class="cp" style="margin:18px 0 0;font-size:22px;line-height:1.35;color:#20243A">Your companion tells you how it went.</p>
      <div style="display:flex;align-items:flex-end;gap:22px;margin-top:auto" aria-hidden="true">
        <span class="sp cat-busy" style="width:96px;height:96px"></span>
        <p class="bub cp" style="margin:0 0 34px;padding:12px 18px 14px;border-width:2px;border-radius:16px;font-size:20px;line-height:1.25;color:#20243A">Kept your status green.</p>
      </div>
      <div style="display:flex;flex-direction:column;gap:22px;margin-top:40px">
        <div><span style="display:block;font-weight:800;font-stretch:75%;font-size:20px;color:var(--ink)">Office paper, not a settings panel</span>
          <p style="{P};margin-top:6px">The interior borrows the front-desk message pad: printed labels, typed values, thin rules and one ink. It reads like a note someone left on your desk.</p></div>
        <div><span style="display:block;font-weight:800;font-stretch:75%;font-size:20px;color:var(--ink)">Three plies, one ink</span>
          <p style="{P};margin-top:6px">White for Overview, canary for Schedule, pink for the panel and Appearance. The ink is the accent you pick: red, blue, violet, green or black.</p></div>
        <div><span style="display:block;font-weight:800;font-stretch:75%;font-size:20px;color:var(--ink)">The companion does the talking</span>
          <p style="{P};margin-top:6px">The eleven pixel companions keep their art and loops. What Still Here has to say sits in a bubble beside them, in the same dry voice as before.</p></div>
      </div>
    </div>
    <div style="display:flex;flex-direction:column">
      <h3 style="{H3}">The menu, after Museas</h3>
      <p style="{P};margin-top:10px;max-width:560px">Museas taught the menu its structure and its finish. Still Here keeps that structure and prints it in its own paper and ink.</p>
      <div style="margin-top:14px;border-top:{THIN}">{rows_html}</div>
    </div>
  </div>
</div>'''
    return page("Still Here, the idea", body, extra_css=EXTRA, sprites=["cat-busy"], w=1440, h=900)


# ---------------------------------------------------------------- System
def system():
    plies = "".join(f'''<div style="display:flex;flex-direction:column;gap:10px">
        <span style="display:block;height:150px;background:{c};box-shadow:inset 0 0 0 1px rgba(0,0,0,.12)"></span>
        <span style="font-weight:800;font-stretch:75%;font-size:17px;color:var(--ink)">{n}</span>
        <span class="cp" style="font-size:13px;color:#20243A">{c}</span><span style="{P};font-size:13px">{u}</span></div>'''
                    for n, c, u in (("White ply", PLY["white"], "Overview, first launch"), ("Canary ply", PLY["canary"], "Schedule, the day sky"), ("Pink ply", PLY["pink"], "Panel, Appearance")))
    inks = "".join(f'''<div style="display:flex;flex-direction:column;gap:8px">
        <span style="display:block;height:64px;background:{c}"></span>
        <span style="font-weight:800;font-stretch:75%;font-size:15px;color:#20243A">{n}</span>
        <span class="cp" style="font-size:12px;color:#20243A">{c} · {r}</span></div>'''
                   for n, c, r in (("Red", INKS["Red"], "6.3:1"), ("Blue", INKS["Blue"], "5.8:1"), ("Violet", INKS["Violet"], "5.6:1"), ("Green", INKS["Green"], "5.8:1"), ("Black", INKS["Black"], "10.3:1")))
    type_rows = [
        ('<span style="font-weight:900;font-stretch:62%;font-size:44px;line-height:1;letter-spacing:.02em;color:var(--ink)">STILL HERE</span>', "Archivo Condensed Black", "Wordmark and titles. Width 62, weight 900."),
        ('<span class="lb" style="font-size:13px">' + icon("nudge", 13) + 'Last nudge · Stop after</span>', "Archivo Condensed Bold", "Printed labels, pills, tabs. 11 pt caps, +0.1 em."),
        ('<span class="cp" style="font-size:22px;font-weight:700;color:#20243A">Keeping your Mac awake</span><span class="cp" style="display:block;margin-top:4px;font-size:15px;color:#4D4859">Work ends in 2 h 15 min</span>', "Courier Prime", "Everything the app fills in: status, times, what the companion says."),
        ('<span class="sf" style="font-size:17px;color:#20243A">Settings…  ·  Quit Still Here</span><span class="hint" style="display:block;margin-top:4px">Only while you’re away. It never clicks or types.</span>', "SF Pro, the system face", "Menu rows and longer hints, so the panel still behaves like a Mac menu."),
    ]
    type_html = "".join(f'''<div style="display:grid;grid-template-columns:minmax(0,1fr) 300px;gap:32px;align-items:center;padding:16px 0;border-bottom:{THIN}">
        <div>{spec}</div><div><span style="display:block;font-weight:800;font-stretch:75%;font-size:15px;color:#20243A">{face}</span><p style="{P};font-size:13px;margin-top:3px">{use}</p></div></div>''' for spec, face, use in type_rows)

    def ctl(label, html):
        return f'<div style="display:flex;flex-direction:column;gap:10px;align-items:flex-start"><div style="min-height:34px;display:flex;align-items:center;gap:10px">{html}</div><span class="lb" style="font-size:11px;color:#4D4859">{label}</span></div>'
    controls = "".join([
        ctl("Switch on, off, focus", '<button type="button" class="sw on" role="switch" aria-checked="true" aria-label="On"><span class="k"></span></button><button type="button" class="sw" role="switch" aria-checked="false" aria-label="Off"><span class="k"></span></button><button type="button" class="sw on fx" role="switch" aria-checked="true" aria-label="Focused"><span class="k"></span></button>'),
        ctl("Pill: rest, hover, chosen, focus", '<button type="button" class="pill" style="flex:none;width:58px">1 h</button><button type="button" class="pill hv" style="flex:none;width:58px">2 h</button><button type="button" class="pill on" style="flex:none;width:58px">4 h</button><button type="button" class="pill fx" style="flex:none;width:58px">30 s</button>'),
        ctl("Button: main, other", '<button type="button" class="btn on">' + icon("pause", 13, 2) + 'Stop</button><button type="button" class="btn">Change…</button>'),
        ctl("Field: rest, error", '<label class="field" style="width:96px"><span class="lb" style="font-size:11px">From</span><input aria-label="Start" value="10:00" style="width:52px;border:0;background:transparent;font:inherit;color:inherit;padding:0"></label><label class="field" style="width:96px;border-bottom-style:dashed"><span class="lb" style="font-size:11px">Or</span><input aria-label="Custom" value="soon" style="width:52px;border:0;background:transparent;font:inherit;color:inherit;padding:0"></label>'),
        ctl("Day: on, off", '<button type="button" class="day on">Mon</button><button type="button" class="day">Sat</button>'),
        ctl("Tab: current, other", '<span class="tab on">' + icon("overview", 14) + 'Overview</span><span class="tab">' + icon("schedule", 14) + 'Schedule</span>'),
        ctl("Menu row: rest, hover", '<div style="width:220px;background:' + PLY["pink"] + ';padding:4px"><button type="button" class="mrow"><span>Settings…</span><span style="color:#4D4859">⌘,</span></button><button type="button" class="mrow hv"><span>Quit Still Here</span><span style="color:#4D4859">⌘Q</span></button></div>'),
        ctl("Speech bubble", '<div style="display:flex;align-items:flex-end;gap:12px;background:' + PLY["pink"] + ';padding:10px 14px"><span class="sp cat-busy" style="width:48px;height:48px" aria-hidden="true"></span><p class="bub v" style="margin:0 0 16px">Buffering enthusiasm…</p></div>'),
    ])
    comps = ["cat", "ghost", "frog", "bunny", "owl", "duck", "hamster", "sprout", "palm", "mug", "dot"]
    lineup = "".join(f'<div style="display:flex;flex-direction:column;align-items:center;gap:10px"><span class="sp {c}-busy" style="width:48px;height:48px" aria-hidden="true"></span><span class="lb" style="font-size:11px">{c}</span></div>' for c in comps)
    body = f'''<div style="{ROOT};width:1440px;height:1460px;box-sizing:border-box;padding:64px;background:{PLY["white"]};color:#20243A;font-family:'Archivo',system-ui,sans-serif">
  <div style="display:flex;align-items:flex-end;justify-content:space-between;gap:48px;padding-bottom:26px;border-bottom:{THIN}">
    <h2 style="{H2};font-size:64px">The system</h2>
    <p style="{P};width:520px;font-size:16px">Three papers, five inks, two printed voices and the system face. Every control is a standard Mac control, printed in the chosen ink.</p>
  </div>
  <section style="display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:56px;margin-top:40px">
    <div><h3 style="{H3}">Paper</h3><div style="display:grid;grid-template-columns:repeat(3, minmax(0, 1fr));gap:18px;margin-top:20px">{plies}</div></div>
    <div><h3 style="{H3}">Ink</h3><p style="{P};margin-top:8px;font-size:13px">The accent you pick in Appearance. Contrast is on the pink ply, the lowest of the three; all pass 4.5:1.</p>
      <div style="display:grid;grid-template-columns:repeat(5, minmax(0, 1fr));gap:12px;margin-top:16px">{inks}</div>
      <div style="display:flex;gap:28px;margin-top:22px;font-size:13px">
        <span>{chip("#20243A")} <span class="cp">#20243A</span> typed text</span><span>{chip("#4D4859")} <span class="cp">#4D4859</span> secondary</span><span>{chip("#F9F9F6", ring=True)} <span class="cp">#F9F9F6</span> bubble</span></div></div>
  </section>
  <section style="margin-top:48px"><h3 style="{H3}">Type</h3><div style="margin-top:12px;border-top:{THIN}">{type_html}</div></section>
  <section style="margin-top:48px"><h3 style="{H3}">Controls</h3>
    <div style="display:grid;grid-template-columns:repeat(4, minmax(0, 1fr));gap:30px 36px;margin-top:22px">{controls}</div></section>
  <section style="display:grid;grid-template-columns:minmax(0,1.2fr) minmax(0,1fr);gap:56px;margin-top:48px">
    <div><h3 style="{H3}">Companions, one scale</h3><p style="{P};margin-top:8px;font-size:13px">Three points per pixel, one baseline, everywhere. The art is not redrawn: only its frame changed.</p>
      <div style="display:flex;justify-content:space-between;margin-top:22px;padding-bottom:12px;border-bottom:1.5px solid var(--ink)">{lineup}</div></div>
    <div><h3 style="{H3}">Motion and measure</h3>
      <ul style="margin:14px 0 0;padding:0 0 0 18px;font-family:-apple-system,BlinkMacSystemFont,system-ui,sans-serif;font-size:14px;line-height:1.55;color:#20243A">
        <li>Status lines type in once when the panel opens, 24 ms a character.</li>
        <li>The bubble pops in once, 300 ms; a state change swaps the line in place.</li>
        <li>Companions loop at their own frame rate; with Reduce Motion all of it holds still.</li>
        <li>Panel 300 pt; content edge 14 pt; menu rows 24 pt; pills 26 pt.</li>
        <li>Corners: window and panel 12, bubble 10, pills and tabs fully round.</li>
      </ul></div>
  </section>
</div>'''
    return page("Still Here, the system", body, extra_css=EXTRA, sprites=[f"{c}-busy" for c in comps], w=1440, h=1460)


# ---------------------------------------------------------------- Handoff
def table(head, rows, widths):
    th = "".join(f'<th scope="col" style="width:{w}%">{h}</th>' for h, w in zip(head, widths))
    body = "".join("<tr>" + "".join((f'<th scope="row">{c}</th>' if i == 0 else f"<td>{c}</td>") for i, c in enumerate(r)) + "</tr>" for r in rows)
    return f'<table class="t"><thead><tr>{th}</tr></thead><tbody>{body}</tbody></table>'


def handoff():
    colors = table(["Token", "Light", "Carbon", "Used for"], [
        ["<code>Ply.panel</code>", f'{chip(PLY["pink"], 14, True)} <code>#F5CBD3</code>', f'{chip("#1D1E24", 14)} <code>#1D1E24</code>', "Panel and Appearance ground"],
        ["<code>Ply.overview</code>", f'{chip(PLY["white"], 14, True)} <code>#F9F9F6</code>', f'{chip("#1D1E24", 14)} <code>#1D1E24</code>', "Overview and first launch ground"],
        ["<code>Ply.schedule</code>", f'{chip(PLY["canary"], 14, True)} <code>#F6E9A0</code>', f'{chip("#1D1E24", 14)} <code>#1D1E24</code>', "Schedule ground, the day sky"],
        ["<code>Ink.accent</code>", f'{chip(INK, 14)} <code>#8A1C32</code>', f'{chip("#F2B9C5", 14)} <code>#F2B9C5</code>', "Labels, rules, pills, switches, icons"],
        ["<code>Ink.typed</code>", f'{chip("#20243A", 14)} <code>#20243A</code>', f'{chip("#ECEAEE", 14, True)} <code>#ECEAEE</code>', "Status, values, what the companion says"],
        ["<code>Ink.secondary</code>", f'{chip("#4D4859", 14)} <code>#4D4859</code>', f'{chip("#B7A9B1", 14)} <code>#B7A9B1</code>', "Detail lines, hints, shortcuts"],
        ["<code>Ink.rule</code>", "accent at 38%", "accent at 38%", "Every divider and field row"],
        ["<code>Ply.bubble</code>", f'{chip("#F9F9F6", 14, True)} <code>#F9F9F6</code>', f'{chip("#2A2B33", 14)} <code>#2A2B33</code>', "Speech bubble fill"],
    ], [18, 22, 22, 38])
    inks = table(["Ink", "Saved as", "Hex", "On pink", "On white"], [
        ["Red, new default", "<code>peach</code>", "<code>#8A1C32</code>", "6.3:1", "8.7:1"],
        ["Blue", "<code>blue</code>", "<code>#1F45A8</code>", "5.8:1", "8.0:1"],
        ["Violet", "<code>lilac</code>", "<code>#583BA0</code>", "5.6:1", "7.8:1"],
        ["Green", "<code>sage</code>", "<code>#14573F</code>", "5.8:1", "8.1:1"],
        ["Black", "<code>graphite</code>", "<code>#26262B</code>", "10.3:1", "14.3:1"],
    ], [28, 18, 20, 17, 17])
    types = table(["Role", "Face", "Setting", "SwiftUI"], [
        ["Wordmark", "Archivo", "width 62, 900, 17 pt, +0.02 em", "<code>.custom(\"Archivo\", size: 17)</code> + <code>.width(.compressed)</code>"],
        ["Label, pill, tab", "Archivo", "width 75, 700, 11 pt caps, +0.1 em", "<code>Font.printedLabel</code>"],
        ["Status", "Courier Prime", "Bold 16 pt panel, 30 pt Overview", "<code>Font.typedTitle</code>"],
        ["Value, companion line", "Courier Prime", "Regular 13 pt", "<code>Font.typed</code>"],
        ["Menu row, hint", "SF Pro", "13 pt, 12.5 pt", "<code>.body</code>, <code>.subheadline</code>"],
    ], [20, 18, 30, 32])
    comps = table(["In the design", "Today in code", "Change"], [
        ["Status block, last nudge, day rule", "<code>MenuPanel.stateRow</code>, <code>WorkdayBar</code>", "Typed status over a thin rule; one fact row; the rule with a square for now"],
        ["Companion with a bubble", "<code>QuipText</code> in the bar caption", "<code>CompanionSays</code>: the 48 pt sprite and a <code>SpeechBubble</code> shape with a tail"],
        ["Pill", "<code>Chip</code>", "Outline in ink, solid when chosen; same API"],
        ["Printed switch", "<code>Toggle(.switch)</code>", "<code>PrintedSwitchStyle</code>: ink track, ply knob"],
        ["Tabs in the title bar", "<code>SettingsSidebar</code>", "Pill tabs beside the wordmark; the sidebar goes"],
        ["Thin-rule rows", "<code>SettingsGroup</code>, <code>SettingsRow</code>, <code>IconTile</code>", "No grey groups or colour tiles: label, hint, control, one rule"],
        ["Print scene", "<code>MascotScene</code>", "Two colours: canary sky, ink sun; at night ink sky, pink moon and stars"],
        ["Week grid", "none", "<code>WeekGrid</code>: seven rows on a 24-hour scale, now as a hairline"],
    ], [26, 30, 44])
    body = f'''<div style="{ROOT};width:1440px;height:1280px;box-sizing:border-box;padding:64px;background:{PLY["white"]};color:#20243A;font-family:'Archivo',system-ui,sans-serif">
  <div style="display:flex;align-items:flex-end;justify-content:space-between;gap:48px;padding-bottom:26px;border-bottom:{THIN}">
    <h2 style="{H2};font-size:64px">Handoff to SwiftUI</h2>
    <p style="{P};width:560px;font-size:16px">Tokens and components for the rebuild. Bundle Archivo (variable, width and weight) and Courier Prime, both under the SIL Open Font License. Saved settings keep their raw values.</p>
  </div>
  <div style="display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:56px;margin-top:40px">
    <section><h3 style="{H3}">Colour</h3><div style="margin-top:14px">{colors}</div></section>
    <section style="display:flex;flex-direction:column;gap:40px">
      <div><h3 style="{H3}">Inks</h3><div style="margin-top:14px">{inks}</div></div>
      <div><h3 style="{H3}">Type</h3><div style="margin-top:14px">{types}</div></div>
    </section>
  </div>
  <section style="margin-top:44px"><h3 style="{H3}">Components</h3><div style="margin-top:14px">{comps}</div></section>
</div>'''
    return page("Still Here, handoff to SwiftUI", body, extra_css=EXTRA, w=1440, h=1280)


if __name__ == "__main__":
    write("Idea.dc.html", idea())
    write("System.dc.html", system())
    write("Handoff.dc.html", handoff())
    print("ok")
