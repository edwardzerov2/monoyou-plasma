#!/usr/bin/env bash
# Keep the entry point last so an incomplete curl download cannot start an install.
set -euo pipefail

download() {
    curl -fsSL --proto '=https' --proto-redir '=https' --retry 2 \
        --connect-timeout 10 --max-time 120 "$1" -o "$2"
}

ask() {
    local answer
    while true; do
        printf '%s [y/N] ' "$1" >&3
        IFS= read -r -u 3 answer || exit 1
        case ${answer,,} in
            y|yes) return 0 ;;
            n|no|'') return 1 ;;
        esac
    done
}

select_variant() {
    local choice
    printf '\n1) Cold\n2) Neutral\n3) Warm\n' >&3
    while true; do
        printf 'Select a variant: ' >&3
        IFS= read -r -u 3 choice || exit 1
        case $choice in
            1) variant=cold; return ;;
            2) variant=neutral; return ;;
            3) variant=warm; return ;;
        esac
    done
}

package_tool() {
    python3 - "$@" <<'PYTHON'
import json
import os
from pathlib import Path
import re
import shutil
import sys
import tarfile
from tempfile import TemporaryDirectory

operation, *args = sys.argv[1:]

def replace_files(pairs):
    staged = []
    committed = []
    from contextlib import ExitStack
    with ExitStack() as stack:
        for source, destination in pairs:
            destination.parent.mkdir(parents=True, exist_ok=True)
            stage = Path(stack.enter_context(TemporaryDirectory(dir=destination.parent)))
            candidate = stage / "new"
            if source.is_dir() and not source.is_symlink():
                shutil.copytree(source, candidate, symlinks=True)
            else:
                shutil.copy2(source, candidate, follow_symlinks=False)
            staged.append((candidate, destination, stage / "old"))
        try:
            for candidate, destination, old in staged:
                if os.path.lexists(destination):
                    destination.rename(old)
                committed.append((destination, old))
                candidate.rename(destination)
        except OSError:
            for destination, old in reversed(committed):
                if os.path.lexists(destination):
                    destination.rename(old.parent / "failed")
                if os.path.lexists(old):
                    old.rename(destination)
            raise

if operation == "release":
    release = json.loads(Path(args[0]).read_text())
    tag = release["tag_name"]
    if release["draft"] or release["prerelease"] or not re.fullmatch(r"[vV]?\d+\.\d+\.\d+", tag):
        sys.exit("Unexpected stable release tag")
    print(tag)
elif operation == "asset":
    release_file, name = args
    release = json.loads(Path(release_file).read_text())
    if not any(asset["name"] == name for asset in release["assets"]):
        sys.exit(f"Stable release asset unavailable: {name}")
elif operation == "extract":
    archive, destination = args
    with tarfile.open(archive, "r:gz") as package:
        package.extractall(destination, filter="data")
elif operation == "install":
    replace_files([(Path(source), Path(destination)) for source, destination in zip(args[::2], args[1::2])])
elif operation == "override":
    source, root, backup, work = map(Path, args)
    if root.is_symlink() or not (source / "assets").is_dir():
        sys.exit("Invalid GTK configuration directory or missing GTK theme assets")
    backup.mkdir(parents=True, exist_ok=True)
    pairs = []
    for name in ("gtk.css", "gtk-dark.css", "monoyou-assets"):
        destination = root / name
        if os.path.lexists(destination):
            pairs.append((destination, backup / name))
    files = work / "override"
    files.mkdir()
    for name in ("gtk.css", "gtk-dark.css"):
        css = source / name
        if name == "gtk-dark.css" and not css.exists():
            css = source / "gtk.css"
        (files / name).write_text(re.sub(r"""(url\(\s*["']?)assets/""", r"\1monoyou-assets/", css.read_text()))
    pairs.extend((files / name, root / name) for name in ("gtk.css", "gtk-dark.css"))
    pairs.append((source / "assets", root / "monoyou-assets"))
    replace_files(pairs)
PYTHON
}

fetch_package() {
    local project=$1 name=$2 release tag archive package_name
    release=$work/$project.json
    if [[ ! -f $release ]]; then
        download "https://api.github.com/repos/edwardzerov2/monoyou-$project/releases/latest" "$release"
    fi
    tag=$(package_tool release "$release")
    package_name=${name//TAG/$tag}
    archive=$work/$project/$package_name
    unpacked=${archive%.tar.gz}
    release_tag=$tag
    if [[ ! -d $unpacked ]]; then
        package_tool asset "$release" "$package_name"
        mkdir -p -- "$work/$project"
        download "https://github.com/edwardzerov2/monoyou-$project/releases/download/$tag/$package_name" "$archive"
        mkdir -- "$unpacked"
        package_tool extract "$archive" "$unpacked"
    fi
}

install_plasma_and_konsole() {
    local style scheme theme
    local konsole_source=https://raw.githubusercontent.com/edwardzerov2/monoyou-themes/main/apps/konsole
    local -a files=()
    printf '\nDownloading the latest stable MonoYou Plasma release...\n'
    fetch_package plasma monoyou-plasma.tar.gz
    style=$unpacked/monoyou
    [[ -s $style/metadata.json ]] || { printf 'Invalid Plasma Style package.\n' >&2; return 1; }
    fetch_package plasma "monoyou-$variant.tar.gz"
    scheme=monoyou-$variant.colors
    files+=("$style" "$data/plasma/desktoptheme/monoyou" "$unpacked/$scheme" "$data/color-schemes/$scheme")

    printf 'Downloading the MonoYou Konsole color scheme...\n'
    theme=monoyou-${variant}${konsole_suffix}.colorscheme
    download "$konsole_source/$theme" "$work/$theme"
    files+=("$work/$theme" "$data/konsole/$theme")

    package_tool install "${files[@]}"
    printf 'Installed Plasma Style and %s color schemes for Plasma (%s) and Konsole.\n' "${variant^}" "$release_tag"
}

install_component() {
    local component=$1 kind=${1%%-*} variant=${1#*-} theme source
    case $kind in
        folders)
            fetch_package folders monoyou-folders-TAG.tar.gz
            theme=MonoYou-Folders-${variant^}
            source=$unpacked/monoyou-folders-$release_tag/icons/$theme
            [[ -s $source/index.theme ]] || { printf 'Invalid folder icon package.\n' >&2; return 1; }
            package_tool install "$source" "$data/icons/$theme"
            ;;
        cursors|semantic)
            fetch_package cursors monoyou-cursors-TAG.tar.gz
            theme=MonoYou-Cursors-${variant^}
            if [[ $kind == semantic ]]; then theme+=-Semantic; fi
            source=$unpacked/cursor-themes/$theme
            [[ -s $source/index.theme && -d $source/cursors ]] || { printf 'Invalid cursor package.\n' >&2; return 1; }
            package_tool install "$source" "$data/icons/$theme"
            ;;
        gtk)
            fetch_package gnome "monoyou-gnome-${variant^}-TAG.tar.gz"
            theme=MonoYou-${variant^}-Compact
            source=$unpacked/$theme
            [[ -s $source/gtk-3.0/gtk.css && -s $source/gtk-4.0/gtk.css ]] ||
                { printf 'Invalid GTK theme package.\n' >&2; return 1; }
            package_tool install "$source/gtk-3.0" "$data/themes/$theme/gtk-3.0" \
                "$source/gtk-4.0" "$data/themes/$theme/gtk-4.0"
            ;;
    esac
    printf 'Installed %s (%s).\n' "$component" "$release_tag"
}

apply_override() {
    local variant=$1 config state source backup
    config=${XDG_CONFIG_HOME:-}
    state=${XDG_STATE_HOME:-}
    [[ $config == /* ]] || config=$HOME/.config
    [[ $state == /* ]] || state=$HOME/.local/state
    source=$data/themes/MonoYou-${variant^}-Compact/gtk-4.0
    if [[ ! -s $source/gtk.css ]]; then
        printf 'Install the %s GTK theme before applying the libadwaita override.\n' "${variant^}" >&2
        return 1
    fi
    state=$state/monoyou/plasma/backups
    mkdir -p -- "$state"
    backup=$(mktemp -d "$state/libadwaita.XXXXXXXX")
    package_tool override "$source" "$config/gtk-4.0" "$backup" "$work"
    printf 'Applied the %s libadwaita override. Backup: %s\n' "${variant^}" "$backup"
}

install_extras() {
    printf '\nMonoYou Folder Icons use Papirus-Dark as a fallback for icons the theme does not include. Install Papirus separately.\n' >&3
    if ask 'Install MonoYou folder icons?'; then
        install_component "folders-$variant"
    fi
    if ask 'Install MonoYou cursors?'; then
        install_component "$cursor_kind-$variant"
    fi

    if ask 'Install the MonoYou GTK theme?'; then
        install_component "gtk-$variant"
    fi
    if ask 'Apply the libadwaita override?'; then
        apply_override "$variant"
    fi
}

main() {
    local work data unpacked release_tag variant
    local konsole_suffix= cursor_kind=cursors
    case ${1:-} in
        -h|--help)
            printf 'Usage: bash install.sh\nInstalls MonoYou Plasma, Konsole, and optional themes.\n'
            return ;;
        '') ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; return 1 ;;
    esac
    if ! { exec 3<>/dev/tty; } 2>/dev/null; then
        printf 'An interactive terminal is required.\n' >&2
        return 1
    fi
    if ! python3 -c 'import tarfile; assert hasattr(tarfile, "data_filter")' 2>/dev/null; then
        printf 'Python 3 with tarfile extraction filters is required.\n' >&2
        return 1
    fi
    data=${XDG_DATA_HOME:-}
    [[ $data == /* ]] || data=$HOME/.local/share
    work=$(mktemp -d)
    # Expand the path now so cleanup also works after main returns.
    trap "rm -rf -- $(printf '%q' "$work")" EXIT
    trap 'exit 1' HUP INT TERM

    printf '\nMonoYou Plasma Installer\n'
    select_variant
    printf '\nSemantic keeps the monochromatic base and adds muted colors to the terminal palette and cursor badges.\n' >&3
    if ask 'Use the Semantic edition for Konsole and optional cursors?'; then
        konsole_suffix=-semantic
        cursor_kind=semantic
    fi
    install_plasma_and_konsole
    install_extras
    printf '\nInstallation complete. Select the installed themes in System Settings.\n'
}

main "$@"
