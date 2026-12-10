#!/usr/bin/env python3
"""Built.dc.html: the shipped SwiftUI screens, as rendered by the app's self-check."""
import json
from pathlib import Path
from kit import page, write

THIN = "1px solid color-mix(in srgb,var(--ink) 38%,transparent)"
B = {
    "panel": "2b702302619c8d659a0decf9262d9727", "panelDark": "679f80bddadc15e42a4ef233a38bee9d",
    "overview": "1584c1c9441cce44f77c236face6f770", "schedule": "7cb4375f43745054878cd09ca842a01d",
    "appearanceDark": "2098a51861047e28bb5bcdd616448110", "first": "ddd847dd8c31ad7dc1f41705e5f27e0d",
    "icon": "d2d08f636783e368ab1a5159e7106047",
}


def shot(key, w, h, alt, caption, radius=12, shadow=True):
    sh = "box-shadow:0 18px 40px rgba(0,0,0,.16),0 2px 8px rgba(0,0,0,.1);" if shadow else ""
    return f'''<figure style="margin:0;display:flex;flex-direction:column;gap:12px">
      <img src="/_blob/{B[key]}" alt="{alt}" width="{w}" height="{h}" style="display:block;width:{w}px;height:{h}px;border-radius:{radius}px;{sh}">
      <figcaption style="font-weight:800;font-stretch:75%;font-size:16px;color:var(--ink)">{caption}</figcaption>
    </figure>'''


body = f'''<div style="--ink:#8A1C32;width:1440px;height:1540px;box-sizing:border-box;padding:64px;background:#EFEEEA;color:#20243A;font-family:'Archivo',system-ui,sans-serif">
  <div style="display:flex;align-items:flex-end;justify-content:space-between;gap:48px;padding-bottom:26px;border-bottom:{THIN}">
    <h2 style="margin:0;font-weight:900;font-stretch:62%;font-size:64px;line-height:.9;color:var(--ink)">Built in SwiftUI</h2>
    <p style="margin:0;width:560px;font-size:17px;line-height:1.45;color:#4D4859">The same design in the app itself: SwiftUI and AppKit, Archivo and Courier Prime bundled, paper by day and carbon at night. Every screen here was rendered by the app’s own self-check with the default red ink.</p>
  </div>
  <div style="display:flex;gap:56px;align-items:flex-start;margin-top:44px">
    {shot("panel", 300, 349, "Menu bar panel, light", "Panel, light")}
    {shot("panelDark", 300, 349, "Menu bar panel, carbon", "Panel, carbon")}
    <figure style="margin:0 0 0 auto;display:flex;flex-direction:column;gap:12px;align-items:flex-start">
      <img src="/_blob/{B["icon"]}" alt="The new app icon" width="300" height="300" style="display:block;width:300px;height:300px">
      <figcaption style="font-weight:800;font-stretch:75%;font-size:16px;color:var(--ink)">App icon</figcaption>
    </figure>
  </div>
  <div style="display:grid;grid-template-columns:repeat(2, minmax(0, 1fr));gap:48px 56px;margin-top:56px">
    {shot("overview", 628, 371, "Settings, Overview", "Settings, Overview")}
    {shot("first", 628, 371, "First launch", "First launch")}
    {shot("schedule", 628, 371, "Settings, Schedule", "Settings, Schedule")}
    {shot("appearanceDark", 628, 371, "Settings, Appearance in carbon", "Settings, Appearance, carbon")}
  </div>
</div>'''
write("Built.dc.html", page("Still Here, built in SwiftUI", body, lang="en", w=1440, h=1540))
c = Path("canvas/project/canvas.json")
j = json.loads(c.read_text())
if not any(p["id"] == "built" for p in j["pages"]):
    j["pages"].append({"id": "built", "name": "Built in SwiftUI"})
j["boards"]["Built.dc.html"] = {"x": 0, "y": 0, "w": 1440, "h": 1540, "title": "Built in SwiftUI", "page": "built"}
if "Built.dc.html" not in j["order"]:
    j["order"].append("Built.dc.html")
c.write_text(json.dumps(j, ensure_ascii=False, indent=2))
print("ok")
