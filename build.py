#!/usr/bin/env python3
"""Build KDE Plasma color schemes from the MonoYou palettes."""

import argparse
import json
from pathlib import Path
import re
from string import Template

ROOT = Path(__file__).resolve().parent
THEMES = ("helius", "luna")
COLORS = ("amber", "amethyst", "cobalt", "copper", "crimson", "lagoon", "pine", "rose", "slate")
PALETTES = ROOT / "palettes"


def load_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


def rgb(color):
    if not isinstance(color, str) or not re.fullmatch(r"#[0-9a-fA-F]{6}", color):
        raise ValueError(f"Expected a #RRGGBB color, got {color!r}")
    return ",".join(str(int(color[index:index + 2], 16)) for index in (1, 3, 5))


def frame_contrast(palette):
    # KSvg Frame uses a linear blend of the window background and foreground.
    # Project overlay2 onto that RGB line to find the closest shared contrast.
    base, text, border = (tuple(map(int, rgb(palette[role]).split(","))) for role in ("base", "text", "overlay2"))
    direction = tuple(foreground - background for background, foreground in zip(base, text))
    offset = tuple(target - background for background, target in zip(base, border))
    denominator = sum(channel * channel for channel in direction)
    if not denominator:
        raise ValueError("Frame contrast requires distinct base and text colors")
    amount = sum(a * b for a, b in zip(offset, direction)) / denominator
    return max(0.0, min(1.0, amount))


def render(template, mode, family, palettes, semantics):
    palette = palettes[family]
    semantic = {role: palettes[source]["step6"] for role, source in semantics.items()}
    # Helius uses a dark accent for selections. Its semantic foregrounds need
    # a lighter shade of the same families on that background.
    selection_semantic = {
        f"selection_{role}": palettes[source]["island1" if mode == "helius" else "step6"]
        for role, source in semantics.items()
    }
    roles = {
        **palette,
        **semantic,
        **selection_semantic,
        "selection_text": palette["base"] if mode == "helius" else palette["text"],
    }
    colors = {role: rgb(color) for role, color in roles.items()}
    scheme = template.substitute(
        variant=f"{mode}-{family}",
        variant_name=f"{mode.title()} {family.title()}",
        frame_contrast=f"{frame_contrast(palette):.6f}",
        **colors,
    )
    # Mirror all active color sets exactly, so no foreground, background or
    # selection changes merely because a window loses focus. ForegroundInactive
    # remains the semantic secondary-text role, not a window-focus state.
    inactive = []
    for group in scheme.strip().split("\n\n"):
        header, *entries = group.splitlines()
        if header.startswith("[Colors:") and header.endswith("]"):
            inactive.append("\n".join([f"{header}[Inactive]", *entries]))
    return scheme.rstrip() + "\n\n" + "\n\n".join(inactive) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("-t", "--theme", type=str.lower, choices=("all", *THEMES), default="all")
    parser.add_argument("-c", "--color", type=str.lower, choices=("all", *COLORS), default="all")
    parser.add_argument("--output", type=Path, default=ROOT / "dist" / "color-schemes")
    args = parser.parse_args()

    themes = THEMES if args.theme == "all" else (args.theme,)
    families = COLORS if args.color == "all" else (args.color,)
    template = Template((ROOT / "src" / "color-scheme.colors.in").read_text(encoding="utf-8"))
    try:
        semantics = load_json(PALETTES / "semantic.json")
        schemes = {}
        for mode in themes:
            palettes = {name: load_json(PALETTES / mode / f"{name}.json") for name in COLORS}
            for family in families:
                schemes[f"{mode}-{family}"] = render(template, mode, family, palettes, semantics)
    except (KeyError, ValueError, OSError) as error:
        parser.error(f"Invalid preset or palette: {error}")

    args.output.mkdir(parents=True, exist_ok=True)
    for name, scheme in schemes.items():
        path = args.output / f"monoyou-{name}.colors"
        path.write_text(scheme, encoding="utf-8")
        print(path)


if __name__ == "__main__":
    main()
