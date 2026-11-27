# MonoYou Plasma
![Status](https://img.shields.io/badge/status-work_in_progress-9298A3?labelColor=454A53)

A minimal monochromatic theme for KDE Plasma, available in three tonal variants: **Cold**, **Neutral** and **Warm**.

Part of the MonoYou ecosystem.

## Components

| Component | Description | Repository | Status |
|---|---|---|---|
| [Plasma Color Schemes](color-schemes/) | Three tonal variants with shared semantic colors. | MonoYou Plasma | Available |
| [Plasma Style](plasma-themes/monoyou/) | A desktop style that follows the active system color scheme. | MonoYou Plasma | Available |
| Cursor Themes | Monochromatic and semantic cursor themes. | [MonoYou Cursors](https://github.com/edwardzerov2/monoyou-cursors) | Available |
| Folder Icons | Papirus-based monochromatic folder icons. | [MonoYou Folders](https://github.com/edwardzerov2/monoyou-folders) | Available |
| Konsole Color Schemes | Monochromatic and semantic terminal color schemes. | [MonoYou Themes](https://github.com/edwardzerov2/monoyou-themes/tree/main/apps/konsole) | Available |
| Application Style | A unified application style for Qt-based interfaces. | MonoYou Plasma | Planned |
| Window Decorations | Minimal window decorations consistent with the MonoYou design language. | MonoYou Plasma | Planned |
| Global Theme | A complete Plasma experience integrating all MonoYou components. | MonoYou Plasma | Planned |

External components are maintained independently within the MonoYou ecosystem.

## Installation

### Manual

Clone the repository:

```sh
git clone https://github.com/edwardzerov2/monoyou-plasma.git
cd monoyou-plasma
```

Install the Color Schemes and Plasma Style:

```sh
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"

install -Dm644 -t "$data_dir/color-schemes" color-schemes/*.colors

mkdir -p "$data_dir/plasma/desktoptheme"
cp -a plasma-themes/monoyou "$data_dir/plasma/desktoptheme/"
```

Select your preferred color scheme and the MonoYou Plasma Style in System Settings.

## Roadmap

### Plasma Components

- [x] Plasma Color Schemes
- [x] Plasma Style
- [ ] Application Styles
- [ ] Window Decorations
- [ ] Global Themes

### External Components

- [x] [Cursor Themes](https://github.com/edwardzerov2/monoyou-cursors)
- [x] [Folder Icons](https://github.com/edwardzerov2/monoyou-folders)
- [x] [Konsole Color Schemes](https://github.com/edwardzerov2/monoyou-themes/tree/main/apps/konsole)

External components are maintained in their respective repositories and will be integrated through the MonoYou Plasma installer.

## Related Projects

- [MonoYou Colors](https://github.com/edwardzerov2/monoyou-colors)
- [MonoYou Cursors](https://github.com/edwardzerov2/monoyou-cursors)
- [MonoYou Folders](https://github.com/edwardzerov2/monoyou-folders)
- [MonoYou Themes](https://github.com/edwardzerov2/monoyou-themes)

## Credits

The Plasma Style is derived from [Darkly 0.5.44](https://github.com/Bali10050/Darkly) and retains its original [GNU General Public License version 2](plasma-themes/monoyou/COPYING).

## License

See [LICENSE](LICENSE) for licensing information.
