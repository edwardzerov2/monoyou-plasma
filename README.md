# MonoYou Plasma

Monochromatic KDE Plasma themes for Helius and Luna. See the [MonoYou website](https://edwardzerov2.github.io/monoyou-colors/) for palettes and the ecosystem.

## Components

| Component | Repository | Helius | Luna |
| :--- | :--- | :---: | :---: |
| Color palettes | [MonoYou Colors](https://github.com/edwardzerov2/monoyou-colors) | ✓ | ✓ |
| Plasma Color Schemes | [MonoYou Plasma](src/color-scheme.colors.in) | ✓ | ✓ |
| Plasma Style | [MonoYou Plasma](plasma/monoyou/) | ✓ | ✓ |
| Window Decorations | — | — | — |
| Application Style | — | — | — |
| Global Theme | — | — | — |
| Cursor Themes | [MonoYou Cursors](https://github.com/edwardzerov2/monoyou-cursors) | ✓ | ✓ |
| Folder Icons | [MonoYou Folders](https://github.com/edwardzerov2/monoyou-folders) | ✓ | ✓ |
| Konsole Color Schemes | [MonoYou Themes](https://github.com/edwardzerov2/monoyou-themes/tree/main/apps/terminals/konsole) | ✓ | ✓ |
| GTK Themes | [MonoYou GNOME](https://github.com/edwardzerov2/monoyou-gnome) | ✓ | ✓ |

## Installation

### From release

Download the [latest release](https://github.com/edwardzerov2/monoyou-plasma/releases/latest), or use the installer (Bash, curl and Python 3.12+):

```bash
curl -fsSL https://raw.githubusercontent.com/edwardzerov2/monoyou-plasma/main/install.sh | bash -s -- -c cobalt
```

Choose a color-family archive containing Helius and Luna together, plus the separate shared Plasma Style archive. The installer validates every downloaded archive with SHA-256 and also recognizes the previous mode archive layout. Omit the color filter to install all 18 schemes and the shared Plasma Style. Use `-t helius` or `-t luna` for a single mode, or `--schemes-only` / `--style-only` for individual components.

For manual installation, extract the color scheme archive into `${XDG_DATA_HOME:-$HOME/.local/share}/color-schemes/` and the shared Style archive into `${XDG_DATA_HOME:-$HOME/.local/share}/plasma/desktoptheme/`. Select the installed components in System Settings. Download `SHA256SUMS` alongside the archives to verify them with `sha256sum --ignore-missing -c SHA256SUMS`. Cursor, folder, Konsole and GTK themes are installed separately from their respective repositories.

The shared Style uses KDE Frameworks 6.20 or newer for the frame color role.

### From source

```bash
git clone https://github.com/edwardzerov2/monoyou-plasma.git
cd monoyou-plasma
bash build.sh -c cobalt
```

## Build

```bash
python3 build.py --package --output dist
```

Produces nine color pairs (e.g. `monoyou-plasma-cobalt.tar.gz`, containing Helius and Luna) plus `monoyou-plasma-style.tar.gz`. Add `-c cobalt` to build one pair and the shared Style. GitHub Actions builds the archives as well.

## Credits & License

Plasma Style derived from [Darkly 0.5.44](https://github.com/Bali10050/Darkly), retaining its [GNU GPL v2 license](plasma/monoyou/COPYING). See [LICENSE](LICENSE).
