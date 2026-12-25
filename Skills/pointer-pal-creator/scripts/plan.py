"""Emit isolated work orders without launching agents or changing the app."""
import argparse
from pathlib import Path
import re

parser = argparse.ArgumentParser()
parser.add_argument("briefs", type=Path)
parser.add_argument("out", type=Path)
args = parser.parse_args()
root = Path.cwd()
if not (root / "Sources/Kit.swift").exists():
    parser.error("Run from the PointerPals repository")
jobs = {}
for line in args.briefs.read_text().splitlines():
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    fields = line.split(maxsplit=1)
    if len(fields) != 2 or not re.fullmatch("[a-z][a-z0-9]*", fields[0]):
        parser.error(f"Expected a lowercase slug followed by a brief in {line!r}")
    slug, brief = fields
    if not slug.startswith("soft"):
        slug = "soft" + slug
    if slug in jobs or (root / "Characters" / f"{slug}.swift").exists():
        parser.error(f"Slug already taken: {slug}")
    jobs[slug] = brief
if not jobs:
    parser.error("No assignments provided")
args.out.mkdir(parents=True, exist_ok=True)
if any(args.out.iterdir()):
    parser.error("Choose an empty output directory")
for slug, brief in jobs.items():
    order = f"""Use $pointer-pal-creator in {root} as a single worker.
Own only Characters/{slug}.swift. Export family_{slug}.

{brief}

Read Contract.md, SoftRig.md and Sources/Gait.swift. Run Scripts/review.sh {slug} and inspect both sheets.
Do not touch other characters, install the app, or spawn further workers.
Report results and paths to the coordinator.
"""
    with (args.out / f"{slug}.md").open("x") as file:
        file.write(order)
print(f"Created {len(jobs)} orders in {args.out}")
