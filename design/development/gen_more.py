#!/usr/bin/env python3
"""InContext, Carbon and Access boards."""
import math
from kit import STATES, PLY, panel, page, write, icon, BLOBS, THEMES
import gen_settings as gs

THIN = "1px solid color-mix(in srgb,var(--ink) 38%,transparent)"

MENUBAR_CSS = """.mb{position:absolute;left:0;right:0;top:0;height:28px;display:flex;align-items:center;gap:20px;padding:0 14px;background:rgba(14,15,18,.66);color:#F4F4F5;font:500 13px/1 -apple-system,BlinkMacSystemFont,system-ui,sans-serif}
.carbon .bub{background:#2A2B33}
.desk{position:relative;overflow:hidden;font-family:"Archivo",system-ui,sans-serif}"""


def menubar(clock="Wed 10 Dec  14:32", lit=True):
    item_bg = "background:rgba(255,255,255,.24);" if lit else ""
    return f'''<div class="mb" aria-hidden="true">
    <b style="font-weight:700">Finder</b><span>File</span><span>Edit</span><span>View</span><span>Go</span><span>Window</span><span>Help</span>
    <div style="margin-left:auto;display:flex;align-items:center;gap:16px">
      <span style="display:flex;align-items:center;justify-content:center;width:28px;height:22px;border-radius:5px;{item_bg}"><span class="sp cat-busy-tpl" style="width:16px;height:16px;filter:invert(1)"></span></span>
      <svg width="17" height="13" viewBox="0 0 17 13" fill="none" stroke="#F4F4F5" stroke-width="1.6" stroke-linecap="round"><path d="M1.5 4.6a10 10 0 0 1 14 0"></path><path d="M4 7.3a6.3 6.3 0 0 1 9 0"></path><path d="M6.6 10a2.6 2.6 0 0 1 3.8 0"></path></svg>
      <svg width="26" height="13" viewBox="0 0 26 13" fill="none"><rect x=".75" y=".75" width="21.5" height="11.5" rx="3" stroke="#F4F4F5" stroke-opacity=".55" stroke-width="1.5"></rect><rect x="2.5" y="2.5" width="16" height="8" rx="1.5" fill="#F4F4F5"></rect><path d="M24 4.5v4" stroke="#F4F4F5" stroke-opacity=".55" stroke-width="1.6" stroke-linecap="round"></path></svg>
      <span>{clock}</span>
    </div>
  </div>'''


def in_context():
    win = gs.window("Overview", PLY["white"], gs.overview_inner)
    body = f'''<div class="desk" style="width:1440px;height:900px;background:#30353C">
  {menubar()}
  <div style="position:absolute;left:104px;top:176px;border-radius:12px;box-shadow:0 32px 70px rgba(0,0,0,.45),0 4px 14px rgba(0,0,0,.25)">{win}</div>
  <div style="position:absolute;left:1088px;top:32px">{panel(STATES["away"], shadow=False).replace("padding:6px 0;color:var(--ink)", "padding:6px 0;color:var(--ink);box-shadow:0 22px 50px rgba(0,0,0,.42),0 2px 10px rgba(0,0,0,.25)", 1)}</div>
</div>'''
    return page("Still Here on the desktop", body, extra_css=gs.EXTRA + "\n" + MENUBAR_CSS,
                sprites=["cat-busy", "cat-rest", "cat-busy-tpl"], w=1440, h=900)


# ---------------------------------------------------------------- Carbon
CARB = THEMES["carbon"]


def carbon_scene(w, h, progress=0.57, quip=None):
    ground = 46
    gtop = h - ground
    x = 12 + (w - 30) * progress
    y = gtop - 14 - (gtop - 44) * math.sin(math.pi * progress)
    out = [f'<div style="position:relative;width:{w}px;height:{h}px;flex:none;background:#26272E;border:1.5px solid var(--ink);overflow:hidden" aria-hidden="true">',
           f'<span style="position:absolute;left:{x:.0f}px;top:{y:.0f}px;width:18px;height:18px;background:{PLY["canary"]}"></span>',
           f'<span style="position:absolute;left:0;right:0;bottom:0;height:{ground - 1.5}px;border-top:1.5px solid var(--ink);background:#1D1E24"></span>',
           f'<span class="sp cat-busy" style="position:absolute;left:34px;bottom:{ground}px;width:48px;height:48px"></span>']
    if quip:
        out.append(f'<p class="bub v" style="position:absolute;left:94px;bottom:{ground + 22}px;width:{w - 128}px;box-sizing:border-box;margin:0;white-space:normal;line-height:1.3">{quip}</p>')
    out.append("</div>")
    return "".join(out)


def carbon_window():
    inner = gs.overview_inner.replace(gs.scene(300, 384, quip="Adding a slide about slides…"),
                                      carbon_scene(300, 384, quip="Adding a slide about slides…"))
    win = gs.window("Overview", CARB["ply"], inner)
    win = win.replace(f"--ink:{gs.INK};--ply:{CARB['ply']};--carbon:#20243A;--sec:#4D4859",
                      f"--ink:{CARB['ink']};--ply:{CARB['ply']};--carbon:{CARB['carbon']};--sec:{CARB['sec']}")
    return win.replace('class="win"', 'class="win carbon"', 1)


def carbon_board():
    p1 = panel(STATES["away"], theme="carbon").replace('<div style="--ink', '<div class="carbon" style="--ink', 1)
    p2 = panel(STATES["paused"], theme="carbon").replace('<div style="--ink', '<div class="carbon" style="--ink', 1)
    body = f'''<div style="--ink:{CARB['ink']};width:1440px;height:900px;box-sizing:border-box;padding:64px;background:#141519;color:{CARB['carbon']};font-family:'Archivo',system-ui,sans-serif">
  <div style="display:flex;align-items:flex-end;justify-content:space-between;gap:48px;padding-bottom:26px;border-bottom:{THIN}">
    <h2 style="margin:0;font-weight:900;font-stretch:62%;font-size:64px;line-height:.9;color:var(--ink)">Carbon, the dark theme</h2>
    <p style="margin:0;width:520px;font-size:17px;line-height:1.45;color:{CARB['sec']}">At night the plies turn into inks: pink prints the labels and rules on carbon paper, typed values stay light. It follows the system appearance.</p>
  </div>
  <div style="display:flex;gap:48px;margin-top:44px;align-items:flex-start">
    {p1}
    <div style="border-radius:12px;box-shadow:0 0 0 1px rgba(255,255,255,.08)">{carbon_window()}</div>
  </div>
</div>'''
    return page("Still Here, dark theme", body, extra_css=gs.EXTRA + "\n" + MENUBAR_CSS, sprites=["cat-busy", "cat-rest"], w=1440, h=900), p2


# ---------------------------------------------------------------- Access, empty states, errors
def fragment(title, inner, ply=PLY["white"], w=480):
    return f'''<figure style="margin:0;display:flex;flex-direction:column;gap:10px;width:{w}px">
      <figcaption style="font-weight:800;font-stretch:75%;font-size:16px;color:var(--ink)">{title}</figcaption>
      <div style="--ply:{ply};background:{ply};padding:18px 20px;border-radius:10px;box-shadow:inset 0 0 0 1px rgba(0,0,0,.08)">{inner}</div>
    </figure>'''


def access_board():
    callout = f'''<div style="display:flex;flex-direction:column;gap:10px;padding:14px 16px;border:1.5px solid var(--ink)">
        <span class="lb">{icon("alert")}Action needed</span>
        <span class="hint" style="color:var(--carbon);font-size:13px">Still Here needs Accessibility access to nudge the pointer. macOS asks first, then switch Still Here on in the list.</span>
        <div><button type="button" class="btn on">{icon("hand", 13)}Allow access…</button></div>
      </div>'''
    no_days = f'''<div style="display:flex;gap:6px">{gs.days_row([])}</div>
      <p class="err" style="margin:12px 0 0;color:var(--sec)">{icon("schedule", 13)}No workdays. Turn on a day above to set its hours.</p>'''
    bad_time = f'''<div style="display:flex;align-items:center;gap:8px">
        {"".join(f'<button type="button" class="pill" style="flex:none;width:64px">{l}</button>' for l in ("30 min", "1 h", "2 h", "4 h"))}
        <label class="field" style="width:96px;border-bottom-style:dashed"><span class="lb" style="font-size:11px">Or</span><input aria-label="Stop after a custom time" value="soon" style="width:52px;border:0;background:transparent;font:inherit;color:inherit;padding:0"></label>
      </div>
      <p class="err" style="margin:10px 0 0">{icon("alert", 13)}Couldn’t read that time. Try 45m, 2h or 1h30m.</p>'''
    bad_interval = f'''<div style="display:flex;align-items:center;gap:8px">
        {"".join(f'<button type="button" class="pill{" on" if l == "2 min" else ""}" style="flex:none;width:64px">{l}</button>' for l in ("30 s", "1 min", "2 min", "5 min"))}
        <label class="field" style="width:96px;border-bottom-style:dashed"><span class="lb" style="font-size:11px">Or</span><input aria-label="Custom interval" value="often" style="width:52px;border:0;background:transparent;font:inherit;color:inherit;padding:0"></label>
      </div>
      <p class="err" style="margin:10px 0 0">{icon("alert", 13)}Couldn’t read that interval. Try 90s or 3m.</p>'''
    body = f'''<div style="--ink:{gs.INK};--ply:{PLY["white"]};--carbon:#20243A;--sec:#4D4859;width:1440px;height:900px;box-sizing:border-box;padding:64px;background:#EFEEEA;color:#20243A;font-family:'Archivo',system-ui,sans-serif">
  <div style="display:flex;align-items:flex-end;justify-content:space-between;gap:48px;padding-bottom:26px;border-bottom:{THIN}">
    <h2 style="margin:0;font-weight:900;font-stretch:62%;font-size:64px;line-height:.9;color:var(--ink)">Access, empty states, errors</h2>
    <p style="margin:0;width:520px;font-size:17px;line-height:1.45;color:#4D4859">Problems print in the same ink, right under the control they are about, and say how to fix them. The only blocking step, Accessibility, gets one button.</p>
  </div>
  <div style="display:flex;gap:56px;margin-top:40px;align-items:flex-start">
    <div style="display:flex;gap:28px;align-items:flex-start">{panel(STATES["access"])}{panel(STATES["granted"])}</div>
    <div style="display:grid;grid-template-columns:repeat(1, minmax(0, 1fr));gap:22px">
      {fragment("Access, in Settings", callout)}
      {fragment("No workdays", no_days, ply=PLY["canary"])}
      {fragment("A time it can’t read", bad_time)}
      {fragment("An interval it can’t read", bad_interval, ply=PLY["canary"])}
    </div>
  </div>
</div>'''
    return page("Still Here access, empty states and errors", body, extra_css=gs.EXTRA, sprites=["cat-busy", "cat-rest"], w=1440, h=900)


if __name__ == "__main__":
    write("InContext.dc.html", in_context())
    cb, _ = carbon_board()
    write("Carbon.dc.html", cb)
    write("Access.dc.html", access_board())
    print("ok")
