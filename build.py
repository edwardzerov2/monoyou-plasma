#!/usr/bin/env python3
"""Build KDE Plasma color schemes from the MonoYou palettes."""

import argparse
import json
from pathlib import Path
import re
from string import Template

ROOT = Path(__file__).resolve().parent

def rgb(color):
    if not isinstance(color, str) or not re.fullmatch(r"#[0-9a-fA-F]{6}", color):
        raise ValueError(f"Expected a #RRGGBB color, got {color!r}")
    return ",".join(str(int(color[index:index + 2], 16)) for index in (1, 3, 5))


def render(template, variant, palette, semantic):
    colors = {role: rgb(color) for role, color in {**palette, **semantic}.items()}
    return template.substitute(variant=variant, variant_name=variant.title(), **colors)


def main():
    template = Template((ROOT / "src" / "color-scheme.colors.in").read_text(encoding="utf-8"))
    palettes_dir = ROOT / "palettes"
    tonal = json.loads((palettes_dir / "tonal.json").read_text(encoding="utf-8"))
    semantic = json.loads((palettes_dir / "semantic.json").read_text(encoding="utf-8"))
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--variant", choices=("all", *tonal), default="all")
    parser.add_argument("--output", type=Path, default=ROOT / "dist" / "color-schemes")
    args = parser.parse_args()

    variants = tonal if args.variant == "all" else (args.variant,)
    try:
        schemes = {name: render(template, name, tonal[name], semantic) for name in variants}
    except (KeyError, ValueError) as error:
        parser.error(f"Invalid preset or palette: {error}")

    args.output.mkdir(parents=True, exist_ok=True)
    for name, scheme in schemes.items():
        path = args.output / f"monoyou-{name}.colors"
        path.write_text(scheme, encoding="utf-8")
        print(path)


if __name__ == "__main__":
    main()
