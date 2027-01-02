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

### Automatic

Requires Bash, curl and Python 3.12+.

```bash
curl -fsSL https://raw.githubusercontent.com/edwardzerov2/monoyou-plasma/main/install.sh | bash
```

Install only a color pair by replacing `bash` with `bash -s -- -c cobalt`. Add `-t helius` or `-t luna` to select one mode. The installer verifies the release checksums before installation. Use `--schemes-only` or `--style-only` to install individual components.

For an interactive selection of mode, color and optional Konsole variant:

```bash
curl -fsSL https://raw.githubusercontent.com/edwardzerov2/monoyou-plasma/main/install.sh | bash -s -- --interactive
```

Konsole schemes are optional. Add `--konsole monochromatic` or `--konsole semantic` to the installer; the same theme and color filters apply.

- **Monochromatic:** ANSI colors follow the selected hue.
- **Semantic:** Six distinct ANSI colors using the semantic palette; background and foreground remain the selected hue.

For example:

```bash
curl -fsSL https://raw.githubusercontent.com/edwardzerov2/monoyou-plasma/main/install.sh | bash -s -- -c cobalt --konsole semantic
```

Both variants can coexist in Konsole. Choose the desired scheme under the profile's Appearance settings. The installer pins and verifies the Konsole theme files independently of the Plasma release.

### Manual

#### From release

Download your preferred color pair from the [latest release](https://github.com/edwardzerov2/monoyou-plasma/releases/latest). Download the shared Plasma Style separately. Verify downloaded archives with `sha256sum --ignore-missing -c SHA256SUMS` (download `SHA256SUMS` alongside them).

```bash
data="${XDG_DATA_HOME:-$HOME/.local/share}"
mkdir -p "$data/color-schemes" "$data/plasma/desktoptheme"
tar -xzf monoyou-plasma-cobalt.tar.gz -C "$data/color-schemes"
tar -xzf monoyou-plasma-style.tar.gz -C "$data/plasma/desktoptheme"
```

Select the installed components in System Settings. The shared Style uses KDE Frameworks 6.20 or newer for the frame color role. The [Konsole schemes](https://github.com/edwardzerov2/monoyou-themes/tree/main/apps/terminals/konsole) and other MonoYou components can also be installed separately.

#### From source

Requires Git, Bash and Python 3.

```bash
git clone https://github.com/edwardzerov2/monoyou-plasma.git
cd monoyou-plasma
bash setup.sh -c cobalt
```

Omit `-c` to install all families. Use `-t helius` or `-t luna` to limit installation to one mode.

## Credits & License

Plasma Style derived from [Darkly 0.5.44](https://github.com/Bali10050/Darkly), retaining its [GNU GPL v2 license](plasma/monoyou/COPYING). See [LICENSE](LICENSE).
