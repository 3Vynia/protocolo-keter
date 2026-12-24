#!/usr/bin/env python3
"""Regenerates game/data/credits/articles.json from the article table in CREDITS.md,
so the in-game credits list every article and author. SCP-001 is marked redacted:
the game shows it blacked out, and CREDITS.md keeps the full credit."""
import json
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
rows = []
for line in (ROOT / "CREDITS.md").read_text(encoding="utf-8").splitlines():
    if not line.startswith("| SCP-"):
        continue
    cells = [c.strip() for c in line.strip("|").split("|")]
    scp, title, authors = cells[0], cells[1], cells[2]
    url = re.search(r"\((https?://[^)]+)\)", title)
    name = scp.split(" ")[0]
    rows.append({"scp": name, "authors": authors, "url": url.group(1) if url else "",
                 "redacted": name == "SCP-001"})
out = ROOT / "game" / "data" / "credits" / "articles.json"
out.write_text("[\n" + ",\n".join("  " + json.dumps(r, ensure_ascii=False) for r in rows) + "\n]\n", encoding="utf-8")
print(f"{len(rows)} articles -> {out.relative_to(ROOT)}")
