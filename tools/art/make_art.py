#!/usr/bin/env python3
"""Generates the game's own illustrations in game/assets/art. Needs rsvg-convert.

Usage: tools/art/make_art.py [text to filter by]
"""
import importlib
import pathlib
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
OUT = HERE.parent.parent / "game/assets/art"
# Everything is flat (Material Expressive) except the logo and the game icon.
MODULES = ["brand", "flat", "flat_scenes", "flat_title", "flat_icons", "flat_events"]
# Figure finish. SCPs only carry the blood their article justifies:
# SCP-173 has the stain on the floor, not on itself; for SCP-049 and SCP-096 none is described.
GORE = {"enemies/scp_173": "dirt", "enemies/scp_049": "dirt", "enemies/scp_096": "dirt",
        "enemies/scp_106": "dirt", "enemies/scp_939": "dirt"}

wanted = sys.argv[1] if len(sys.argv) > 1 else ""
drawings = {}
for name in MODULES:
    drawings.update(importlib.import_module(name).ART)
for key, draw in drawings.items():
    if wanted not in key:
        continue
    target = OUT / f"{key}.png"
    target.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["rsvg-convert", "-o", str(target)], input=draw().encode(), check=True)
    print(target.relative_to(OUT))
