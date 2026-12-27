"""Regression checks for the generated Helius and Luna color schemes."""
import configparser
import gzip
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET


ROOT = Path(__file__).resolve().parents[1]
FAMILIES = ("amber", "amethyst", "cobalt", "copper", "crimson", "lagoon", "pine", "rose", "slate")
MODES = ("helius", "luna")
SETS = ("Button", "Complementary", "Header", "Selection", "Tooltip", "View", "Window")


def rgb(hex_color):
    return ",".join(str(int(hex_color[i:i + 2], 16)) for i in (1, 3, 5))


class ColorSchemes(unittest.TestCase):
    def test_all_presets_keep_focus_colors_and_palette_roles(self):
        with tempfile.TemporaryDirectory() as directory:
            out = Path(directory)
            subprocess.run(
                [sys.executable, str(ROOT / "build.py"), "-t", "all", "-c", "all", "--output", directory],
                check=True, capture_output=True, text=True,
            )
            self.assertEqual(
                {p.name for p in out.glob("*.colors")},
                {f"monoyou-{mode}-{family}.colors" for mode in MODES for family in FAMILIES},
            )
            for mode in MODES:
                for family in FAMILIES:
                    with self.subTest(mode=mode, family=family):
                        palette = json.loads((ROOT / "palettes" / mode / f"{family}.json").read_text())
                        scheme = configparser.ConfigParser(interpolation=None)
                        scheme.optionxform = str
                        scheme.read(out / f"monoyou-{mode}-{family}.colors")
                        for name in SETS:
                            active = f"Colors:{name}"
                            inactive = f"Colors:{name}][Inactive"
                            self.assertEqual(dict(scheme[active]), dict(scheme[inactive]))
                        self.assertEqual(scheme["ColorEffects:Inactive"]["Enable"], "false")
                        self.assertEqual(scheme["ColorEffects:Inactive"]["ChangeSelectionColor"], "false")
                        for key in ("IntensityEffect", "ColorEffect", "ContrastEffect"):
                            self.assertEqual(scheme["ColorEffects:Inactive"][key], "0")
                        for name in ("Window", "Header"):
                            self.assertEqual(scheme[f"Colors:{name}"]["BackgroundNormal"], rgb(palette["base"]))
                        for name in ("Button", "View"):
                            self.assertEqual(scheme[f"Colors:{name}"]["BackgroundNormal"], rgb(palette["island1"]))
                        self.assertEqual(scheme["Colors:View"]["BackgroundAlternate"], rgb(palette["island1"]))
                        self.assertEqual(scheme["Colors:Selection"]["BackgroundNormal"], rgb(palette["accent"]))
                        self.assertEqual(scheme["Colors:Window"]["ForegroundInactive"], rgb(palette["subtext"]))
                        amount = float(scheme["KDE"]["frameContrast"])
                        self.assertGreaterEqual(amount, 0.0)
                        self.assertLessEqual(amount, 1.0)
                        base, text, border = (tuple(map(int, rgb(palette[role]).split(","))) for role in ("base", "text", "overlay2"))
                        mixed = [round(a + (b - a) * amount) for a, b in zip(base, text)]
                        self.assertLessEqual(max(abs(actual - target) for actual, target in zip(mixed, border)), 4)
                        for role, color in (("Background", "base"), ("Foreground", "text"), ("Blend", "text")):
                            self.assertEqual(scheme["WM"][f"active{role}"], rgb(palette[color]))
                            self.assertEqual(scheme["WM"][f"inactive{role}"], rgb(palette[color]))


    def test_shared_style_svg_assets_are_valid_xml(self):
        for path in (ROOT / "plasma" / "monoyou").rglob("*.svg*"):
            with self.subTest(asset=path.relative_to(ROOT)):
                if path.suffix == ".svgz":
                    with gzip.open(path, "rb") as source:
                        root = ET.parse(source).getroot()
                else:
                    root = ET.parse(path).getroot()
                self.assertEqual(root.tag, "{http://www.w3.org/2000/svg}svg")

    def test_popup_and_panel_outlines_use_native_frame_color(self):
        for name in ("dialogs/background.svg", "widgets/panel-background.svg", "solid/widgets/panel-background.svg"):
            with self.subTest(asset=name):
                svg = ET.parse(ROOT / "plasma" / "monoyou" / name)
                outlines = [element for element in svg.iter() if element.get("class") == "ColorScheme-Frame"]
                self.assertEqual(len(outlines), 8)
                for outline in outlines:
                    self.assertEqual(outline.get("fill"), "currentColor")
                    self.assertEqual(float(outline.get("opacity", "1")), 1.0)
                self.assertFalse(any(element.get("class") == "ColorScheme-Text" and element.get("opacity") in (".16", "0.16") for element in svg.iter()))


if __name__ == "__main__":
    unittest.main()
