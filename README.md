# MonoYou Plasma

![Status](https://img.shields.io/badge/status-work_in_progress-9298A3?labelColor=454A53)

A monochromatic theme for KDE Plasma, part of the [MonoYou ecosystem](https://edwardzerov2.github.io/monoyou-colors/#apps).

The new color system combines nine color families with two modes: **Helius** (light) and **Luna** (dark). Each component follows the same palette to keep the desktop visually consistent.

The previous theme files and releases remain available while the project is being updated to the new color system.

## Components

This checklist tracks the new Helius and Luna variants. ✓ = ready; — = not available yet.

| Component | Source | Helius | Luna |
| :--- | :--- | :---: | :---: |
| Plasma Color Schemes | [Source](color-schemes/) | — | — |
| Plasma Style | [Source](plasma-themes/monoyou/) | — | — |
| Window Decorations | Not available | — | — |
| Application Style | Not available | — | — |
| Global Theme | Not available | — | — |

Plasma Color Schemes and Plasma Style already exist for the previous version. Window Decorations, Application Style and Global Theme are not available yet.

## Color system

- **Helius:** Light mode, inspired by the sun.
- **Luna:** Dark mode, inspired by the moon.

Both share the same nine color families. The palette definitions and color roles are documented in [MonoYou Colors](https://github.com/edwardzerov2/monoyou-colors).

## Ecosystem

These components are maintained in their own repositories:

| Component | Repository |
| :--- | :--- |
| Color palettes | [MonoYou Colors](https://github.com/edwardzerov2/monoyou-colors) |
| Cursor Themes | [MonoYou Cursors](https://github.com/edwardzerov2/monoyou-cursors) |
| Folder Icons | [MonoYou Folders](https://github.com/edwardzerov2/monoyou-folders) |
| Konsole Color Schemes | [MonoYou Themes](https://github.com/edwardzerov2/monoyou-themes/tree/main/apps/terminals/konsole) |
| GTK Themes | [MonoYou GNOME](https://github.com/edwardzerov2/monoyou-gnome) |

## Installation

The automated installer and build scripts are being revised for the Helius and Luna palette system. Installation instructions for the new version will be added when the corresponding components are ready.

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

The previous build commands are shown below for reference. The build script is being reviewed for Helius and Luna.

```bash
bash build.sh
```

To select a single legacy variant:

```bash
bash build.sh --theme VARIANT
```

Replace `VARIANT` with `cold`, `neutral`, `warm`, or `all`. These are the previous palette names, not the new Helius and Luna variants.

## Credits

The Plasma Style is derived from [Darkly 0.5.44](https://github.com/Bali10050/Darkly) and retains its original [GNU General Public License version 2](plasma-themes/monoyou/COPYING).

## License

See [LICENSE](LICENSE) for licensing information.
