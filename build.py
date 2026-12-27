#!/usr/bin/env python3
"""Build KDE Plasma color schemes and portable release packages."""

import argparse
import gzip
import io
import json
from pathlib import Path
import re
from string import Template
import tarfile
from tempfile import TemporaryDirectory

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


def write_package(path, members):
    """Write a reproducible, portable tar.gz with no host metadata."""
    with path.open("wb") as raw, gzip.GzipFile(filename="", mode="wb", fileobj=raw, mtime=0) as compressed:
        with tarfile.open(fileobj=compressed, mode="w", format=tarfile.PAX_FORMAT) as archive:
            for name, contents in members:
                info = tarfile.TarInfo(name)
                if contents is None:
                    info.type = tarfile.DIRTYPE
                    info.mode = 0o755
                    archive.addfile(info)
                else:
                    info.size = len(contents)
                    info.mode = 0o644
                    archive.addfile(info, io.BytesIO(contents))


def package_themes(output, schemes):
    """Package Helius and Luna together by color, with shared Style separate."""
    output.mkdir(parents=True, exist_ok=True)
    style = ROOT / "plasma" / "monoyou"
    families = [family for family in COLORS if f"helius-{family}" in schemes]
    names = [f"monoyou-plasma-{family}.tar.gz" for family in families] + ["monoyou-plasma-style.tar.gz"]
    with TemporaryDirectory(prefix=".monoyou-package-", dir=output) as temp:
        stage = Path(temp)
        for family, name in zip(families, names):
            entries = [
                (f"monoyou-{key}.colors", scheme.encode("utf-8"))
                for key, scheme in sorted(schemes.items()) if key.endswith(f"-{family}")
            ]
            write_package(stage / name, entries)

        entries = []
        for path in [style, *sorted(style.rglob("*"))]:
            if path.is_symlink() or (not path.is_file() and not path.is_dir()):
                raise ValueError(f"Unsupported package member: {path}")
            name = path.relative_to(style.parent).as_posix()
            entries.append((name, path.read_bytes() if path.is_file() else None))
        write_package(stage / names[-1], entries)

        # Finish building all archives before replacing any previous output.
        for name in names:
            path = output / name
            (stage / name).replace(path)
            print(path)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("-t", "--theme", type=str.lower, choices=("all", *THEMES), default="all")
    parser.add_argument("-c", "--color", type=str.lower, choices=("all", *COLORS), default="all")
    parser.add_argument("--package", action="store_true", help="Create color-family pairs and the shared Style archive instead of individual schemes.")
    parser.add_argument("--output", type=Path, help="Output directory (default: dist/color-schemes, or dist for packages).")
    args = parser.parse_args()
    if args.package and args.theme != "all":
        parser.error("--package requires both modes (Helius and Luna)")
    output = args.output if args.output is not None else ROOT / "dist" / ("" if args.package else "color-schemes")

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

    try:
        if args.package:
            package_themes(output, schemes)
        else:
            output.mkdir(parents=True, exist_ok=True)
            for name, scheme in schemes.items():
                path = output / f"monoyou-{name}.colors"
                path.write_text(scheme, encoding="utf-8")
                print(path)
    except (ValueError, OSError) as error:
        parser.error(f"Build failed: {error}")


if __name__ == "__main__":
    main()
