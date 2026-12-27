# MonoYou Plasma

![Status](https://img.shields.io/badge/status-active-9298A3?labelColor=454A53)

A minimal monochromatic theme for KDE Plasma, available in three tonal variants: **Cold**, **Neutral**, and **Warm**.

Part of the MonoYou ecosystem, designed to provide a consistent visual experience across desktop environments and applications.

## Design

MonoYou follows a minimal visual language based on monochromatic palettes, subtle borders, rounded corners, and consistent visual hierarchy.

- **Cold** — Cool monochromatic tones.
- **Neutral** — Balanced grayscale tones.
- **Warm** — Warm monochromatic tones.

The optional **Semantic** edition introduces muted colors to terminal palettes and cursor badges while preserving the monochromatic identity.

## Components

| Component | Repository | Status |
|---|---|---|
| Plasma Color Schemes | [MonoYou Plasma](color-schemes/) | Available |
| Plasma Style | [MonoYou Plasma](plasma-themes/monoyou/) | Available |
| Cursor Themes | [MonoYou Cursors](https://github.com/edwardzerov2/monoyou-cursors) | Available |
| Folder Icons | [MonoYou Folders](https://github.com/edwardzerov2/monoyou-folders) | Available |
| Konsole Color Schemes | [MonoYou Themes](https://github.com/edwardzerov2/monoyou-themes/tree/main/apps/terminals/konsole) | Available |
| GTK Themes | [MonoYou GNOME](https://github.com/edwardzerov2/monoyou-gnome) | Available |

External components are maintained independently and integrated through the MonoYou Plasma installer.

## Installation

### Interactive installer

```bash
curl -fsSL https://raw.githubusercontent.com/edwardzerov2/monoyou-plasma/main/install.sh | bash
```

Select your preferred tonal variant and choose between the Original and Semantic editions for supported components.

The installer includes the following core components:

- Plasma Style
- Plasma Color Scheme
- Konsole Color Scheme

Additional components are available during installation:

- Folder Icons
- Cursor Themes
- GTK Theme
- libadwaita Override

All components follow the selected tonal variant.

Packages are retrieved from the latest stable releases of their respective repositories. Konsole color schemes are retrieved from the `main` branch of MonoYou Themes.

### Requirements

- Bash
- curl
- Python 3 with tarfile extraction filters

MonoYou Folder Icons require Papirus-Dark as a fallback for icons not included in the theme. Install Papirus separately if needed.

No root privileges are required.

The installer respects XDG directories, validates package structures, and backs up existing GTK 4 overrides before replacing them.

Backups are stored under:

```text
$XDG_STATE_HOME/monoyou/plasma/backups/
```

The default state directory is `~/.local/state`.

### Manual installation

Download the desired packages from the [Releases](https://github.com/edwardzerov2/monoyou-plasma/releases) page and extract their contents into the corresponding directories.

| Component | Default destination |
|---|---|
| Plasma Color Schemes | `~/.local/share/color-schemes/` |
| Plasma Style | `~/.local/share/plasma/desktoptheme/` |

Select the installed components in KDE System Settings.

### Manual installation

#### From release

Download the desired packages from the [Releases](https://github.com/edwardzerov2/monoyou-plasma/releases) page and extract their contents into the corresponding directories.

| Component | Default destination |
|---|---|
| Plasma Color Schemes | `~/.local/share/color-schemes/` |
| Plasma Style | `~/.local/share/plasma/desktoptheme/` |

#### Local build

Clone the repository:

```bash
git clone https://github.com/edwardzerov2/monoyou-plasma.git
cd monoyou-plasma
```

Build and install all variants:

```bash
bash build.sh
```

Or select a specific variant:

```bash
bash build.sh --theme VARIANT
```

Replace `VARIANT` with `cold`, `neutral`, `warm`, or `all`.

Use `-t` as a shorthand for `--theme`.

Select the installed components in KDE System Settings.

## Roadmap

- [x] Plasma Color Schemes
- [x] Plasma Style
- [x] Palette Generator
- [x] Ecosystem Installer
- [ ] Application Style
- [ ] Window Decorations
- [ ] Global Theme

## MonoYou Ecosystem

MonoYou is developed as a collection of independent projects sharing a common design language.

- [MonoYou Colors](https://github.com/edwardzerov2/monoyou-colors)
- [MonoYou Cursors](https://github.com/edwardzerov2/monoyou-cursors)
- [MonoYou Folders](https://github.com/edwardzerov2/monoyou-folders)
- [MonoYou Themes](https://github.com/edwardzerov2/monoyou-themes)
- [MonoYou GNOME](https://github.com/edwardzerov2/monoyou-gnome)

## Credits

The Plasma Style is derived from [Darkly 0.5.44](https://github.com/Bali10050/Darkly) and retains its original [GNU General Public License version 2](plasma-themes/monoyou/COPYING).

## License

See [LICENSE](LICENSE) for licensing information.
