#!/usr/bin/env python3
"""Make plain-browser previews of the canvas artboards for local screenshots.

The canvas runtime is not available locally, so this fills each {{hole}}
with the defaults below, points /_blob/<id> at the local sprite sheets and
drops the runtime script tag. Only static artboards preview faithfully.
"""
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
blobs = {v: k for k, v in json.loads((HERE / "blobs.json").read_text()).items()}
DEFAULTS = {"ink": "#8A1C32", "companion": "cat"}
out = HERE / "preview"
out.mkdir(exist_ok=True)
names = sys.argv[1:] or [p.name for p in (HERE / "canvas" / "project").glob("*.dc.html")]
for name in names:
    src = (HERE / "canvas" / "project" / name).read_text()
    src = src.replace('<script src="./support.js"></script>', "")
    SPECIAL = {"app-icon": "../../../docs/assets/app-icon.png"}
    src = re.sub(r"/_blob/([0-9a-f]{32})", lambda m: SPECIAL.get(blobs[m.group(1)], f"../sheets/{blobs[m.group(1)]}.svg"), src)
    def fill(m):
        key = m.group(1).strip()
        if key not in DEFAULTS:
            raise SystemExit(f"{name}: no preview default for {{{{{key}}}}}")
        return DEFAULTS[key]
    src = re.sub(r"\{\{\s*([\w.$]+)\s*\}\}", fill, src)
    (out / name.replace(".dc.html", ".html")).write_text(src)
    print("preview/" + name.replace(".dc.html", ".html"))
