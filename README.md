# MonoYou Plasma

![Status](https://img.shields.io/badge/status-work_in_progress-9298A3?labelColor=454A53)

A monochromatic theme for KDE Plasma, part of the [MonoYou ecosystem](https://edwardzerov2.github.io/monoyou-colors/#apps).

The new color system combines nine color families with two modes: **Helius** (light) and **Luna** (dark). Each component follows the same palette to keep the desktop visually consistent.

The previous theme files and releases remain available while the project is being updated to the new color system.

## Components

This checklist tracks the Helius and Luna variants. ✓ = ready; — = not available yet.

| Component | Repository | Helius | Luna |
| :--- | :--- | :---: | :---: |
| Color palettes | [MonoYou Colors](https://github.com/edwardzerov2/monoyou-colors) | ✓ | ✓ |
| Plasma Color Schemes | [MonoYou Plasma](src/color-scheme.colors.in) | — | — |
| Plasma Style | [MonoYou Plasma](plasma/monoyou/) | — | — |
| Window Decorations | — | — | — |
| Application Style | — | — | — |
| Global Theme | — | — | — |
| Cursor Themes | [MonoYou Cursors](https://github.com/edwardzerov2/monoyou-cursors) | — | — |
| Folder Icons | [MonoYou Folders](https://github.com/edwardzerov2/monoyou-folders) | — | — |
| Konsole Color Schemes | [MonoYou Themes](https://github.com/edwardzerov2/monoyou-themes/tree/main/apps/terminals/konsole) | — | — |
| GTK Themes | [MonoYou GNOME](https://github.com/edwardzerov2/monoyou-gnome) | — | — |

The new color schemes can be built from source for testing. Visual validation of Plasma Style and the schemes is pending. Window Decorations, Application Style and Global Theme have not been released yet.

## Installation

The release installer is being revised for the Helius and Luna palette system. Source builds are available for testing.

### Previous version

The packages from the previous color system are still available on the [Releases](https://github.com/edwardzerov2/monoyou-plasma/releases) page. To install them manually, extract the desired components into the appropriate directories:

| Component | Default destination |
| :--- | :--- |
| Plasma Color Schemes | `~/.local/share/color-schemes/` |
| Plasma Style | `~/.local/share/plasma/desktoptheme/` |

Select the installed components in KDE System Settings. The optional MonoYou Folder Icons require Papirus-Dark as a fallback.

### From source

Clone the repository:

```bash
git clone https://github.com/edwardzerov2/monoyou-plasma.git
cd monoyou-plasma
```

Build and install from source:

```bash
bash build.sh --theme luna --color cobalt
```

Use `-t` / `--theme` to select Helius or Luna and `-c` / `--color` to select one of the nine color families. Both filters default to `all`.

To generate color schemes without installing:

```bash
python3 build.py -t helius -c all --output dist/color-schemes
```

Semantic colors use `step6` from Cobalt (links), Amethyst (visited links), Pine (positive), Crimson (negative), and Amber (warnings), shared across color families in each mode. Helius selection foregrounds use lighter shades for contrast on its dark accent.

Window and titlebar backgrounds use `base`; buttons and editable views (including search fields) use `island1`. Normal and alternate view backgrounds match, keeping list rows uniform. Active and inactive window color sets, including selections, use identical values. Secondary text retains its own `subtext` role.

The shared Plasma Style uses the KSvg `ColorScheme-Frame` role (KDE Frameworks 6.20 or newer) for popup and panel outlines. Each generated scheme calibrates `frameContrast` to approximate `overlay2` without duplicating the Style. Some Qt application frames also use this setting.

Check all 18 generated schemes with:

```bash
python3 tests/test_color_schemes.py
```

## Release packages

To build the complete set of archives without installing anything:

```bash
python3 build.py --package --output dist
```

The command creates three reproducible archives:

| Archive | Contents |
| :--- | :--- |
| `monoyou-plasma-helius.tar.gz` | Nine Helius `.colors` files |
| `monoyou-plasma-luna.tar.gz` | Nine Luna `.colors` files |
| `monoyou-plasma-style.tar.gz` | Shared `monoyou/` Plasma Style, including metadata and license |

The [build workflow](.github/workflows/build.yml) validates the source on pushes to `main` and pull requests. Build a downloadable artifact on demand in **Actions → Build MonoYou Plasma → Run workflow**, or when pushing a version tag beginning with `v`. The three archives are bundled in the `monoyou-plasma-packages` workflow artifact and are not automatically published as a GitHub Release.

Run all local checks with:

```bash
python3 -m unittest discover -s tests -p 'test_*.py'
```

The old release installer targets the previous color system; it must be migrated before a new stable release replaces the latest legacy release.

## Credits

The Plasma Style is derived from [Darkly 0.5.44](https://github.com/Bali10050/Darkly) and retains its original [GNU General Public License version 2](plasma/monoyou/COPYING).

## License

See [LICENSE](LICENSE) for licensing information.
