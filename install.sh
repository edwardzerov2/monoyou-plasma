#!/usr/bin/env bash
# Keep the entry point last so an incomplete curl download cannot start an install.
set -euo pipefail

usage() {
    printf '%s\n' \
        'Usage: bash install.sh [-t|--theme helius|luna|all] [-c|--color COLOR|all]' \
        '                       [--schemes-only | --style-only] [-i|--interactive]' \
        '                       [--konsole monochromatic|semantic]' \
        'Install MonoYou Plasma 2.x from its stable release packages.' \
        'Colors: amber, amethyst, cobalt, copper, crimson, lagoon, pine, rose, slate.' \
        'Defaults: all 18 Plasma color schemes and the shared Plasma Style.' \
        'Optional Konsole: monochromatic follows one hue; semantic uses distinct ANSI colors.'
}

download() {
    local url=$1 output=$2
    shift 2
    curl -fsSL --proto '=https' --proto-redir '=https' --retry 2 \
        --connect-timeout 10 --max-time 120 "$@" "$url" -o "$output"
}

package_tool() {
    python3 - "$@" <<'PYTHON'
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import sys
import tarfile
from contextlib import ExitStack
from tempfile import TemporaryDirectory

operation, *args = sys.argv[1:]


def replace_files(pairs):
    staged = []
    committed = []
    with ExitStack() as stack:
        for source, destination in pairs:
            if destination.is_symlink():
                sys.exit(f"Refusing to replace symbolic link: {destination}")
            if destination.exists() and destination.is_dir() != source.is_dir():
                sys.exit(f"Destination type differs: {destination}")
            destination.parent.mkdir(parents=True, exist_ok=True)
            stage = Path(stack.enter_context(TemporaryDirectory(dir=destination.parent)))
            candidate = stage / "new"
            if source.is_dir():
                shutil.copytree(source, candidate)
            else:
                shutil.copy2(source, candidate)
            staged.append((candidate, destination, stage / "old"))
        try:
            for candidate, destination, old in staged:
                if os.path.lexists(destination):
                    destination.rename(old)
                committed.append((destination, old))
                candidate.rename(destination)
        except BaseException:
            for destination, old in reversed(committed):
                if os.path.lexists(destination):
                    destination.rename(old.parent / "failed")
                if os.path.lexists(old):
                    old.rename(destination)
            raise


def read_checksums(path):
    values = {}
    for line in Path(path).read_text(encoding="ascii").splitlines():
        match = re.fullmatch(r"([0-9a-fA-F]{64}) [ *](monoyou-plasma-[a-z]+\.tar\.gz)", line)
        if not match or match[2] in values:
            sys.exit("Invalid SHA256SUMS manifest")
        values[match[2]] = "sha256:" + match[1].lower()
    return values


if operation == "manifest":
    checksums = read_checksums(args[0])
    expected = {f"monoyou-plasma-{family}.tar.gz" for family in args[1:]} | {"monoyou-plasma-style.tar.gz"}
    if set(checksums) != expected:
        sys.exit("Incomplete paired Plasma release checksum manifest")
elif operation == "manifest-asset":
    checksums = read_checksums(args[0])
    if args[1] not in checksums:
        sys.exit(f"Missing release checksum: {args[1]}")
    print(checksums[args[1]])
elif operation == "release":
    release = json.loads(Path(args[0]).read_text())
    tag = release["tag_name"]
    match = re.fullmatch(r"[vV]?(\d+)\.\d+\.\d+", tag)
    if release["draft"] or release["prerelease"] or not match or int(match[1]) < 2:
        sys.exit("MonoYou Plasma 2.x stable release is not available")
    print(tag)
elif operation == "asset":
    release_file, name = args
    release = json.loads(Path(release_file).read_text())
    for asset in release["assets"]:
        if asset["name"] == name and asset.get("state", "uploaded") == "uploaded":
            digest = asset.get("digest")
            if not digest:
                sys.exit(f"Missing release checksum: {name}")
            print(digest)
            break
    else:
        sys.exit(f"Stable release asset unavailable: {name}")
elif operation == "extract":
    archive, destination, digest = args
    if not digest:
        sys.exit("Missing release asset checksum")
    if digest:
        if not re.fullmatch(r"sha256:[0-9a-fA-F]{64}", digest):
            sys.exit("Unsupported release asset digest")
        with open(archive, "rb") as handle:
            actual = hashlib.file_digest(handle, "sha256").hexdigest()
        if actual != digest.split(":")[1].lower():
            sys.exit("Release asset checksum mismatch")
    with tarfile.open(archive, "r:gz") as package:
        seen = set()
        for member in package.getmembers():
            name = PurePosixPath(member.name)
            if name.is_absolute() or ".." in name.parts or not (member.isfile() or member.isdir()) or name in seen:
                sys.exit(f"Unsafe archive member: {member.name}")
            seen.add(name)
        package.extractall(destination, filter="data")
elif operation == "layout":
    release = json.loads(Path(args[0]).read_text())
    families = args[1:]
    assets = {a["name"] for a in release["assets"] if a.get("state", "uploaded") == "uploaded"}
    pairs = {f"monoyou-plasma-{family}.tar.gz" for family in families}
    legacy = {"monoyou-plasma-helius.tar.gz", "monoyou-plasma-luna.tar.gz"}
    if pairs & assets:
        if not pairs <= assets:
            sys.exit("Incomplete paired Plasma release")
        print("paired")
    elif legacy <= assets:
        print("legacy")
    else:
        sys.exit("Stable Plasma color scheme archives unavailable")
elif operation == "schemes":
    directory, *expected_names = args
    root = Path(directory)
    expected = set(expected_names)
    actual = {p.name for p in root.iterdir() if p.is_file() and p.stat().st_size}
    if actual != expected or len(list(root.iterdir())) != len(expected):
        sys.exit("Invalid Plasma color scheme archive")
elif operation == "style":
    root = Path(args[0])
    style = root / "monoyou"
    if sorted(p.name for p in root.iterdir()) != ["monoyou"]:
        sys.exit("Invalid Plasma Style archive")
    meta = json.loads((style / "metadata.json").read_text())
    if meta["KPlugin"]["Id"] != "monoyou" or not (style / "widgets/panel-background.svg").is_file() or not (style / "COPYING").is_file():
        sys.exit("Invalid MonoYou Plasma Style")
elif operation == "verify-file":
    filename, expected = args
    if not re.fullmatch(r"[0-9a-f]{64}", expected):
        sys.exit("Invalid Konsole checksum")
    with open(filename, "rb") as handle:
        actual = hashlib.file_digest(handle, "sha256").hexdigest()
    if actual != expected:
        sys.exit("Konsole scheme checksum mismatch")
elif operation == "install":
    if not args or len(args) % 2:
        sys.exit("Invalid installation plan")
    replace_files([(Path(source), Path(destination)) for source, destination in zip(args[::2], args[1::2])])
else:
    sys.exit(f"Unknown package operation: {operation}")
PYTHON
}

fetch_package() {
    local name=$1 digest url
    if [[ $method == manifest ]]; then
        digest=$(package_tool manifest-asset "$work/SHA256SUMS" "$name")
        url="$release_base/latest/download/$name"
    else
        digest=$(package_tool asset "$work/release.json" "$name")
        url="$release_base/download/$release_tag/$name"
    fi
    unpacked="$work/${name%.tar.gz}"
    download "$url" "$work/$name"
    mkdir -- "$unpacked"
    package_tool extract "$work/$name" "$unpacked" "$digest"
}

# Konsole schemes are supplemental application themes. Pin the source
# snapshot and verify every selected scheme before installing any component.
konsole_checksums() {
    cat <<'CHECKSUMS'
d7b272c916e368487ec856c04af8d86eeeb3118390f9dce61e37ed3faafefbdc monoyou-helius-amber.colorscheme
6b2aa4f3375833d3e8a653ce8689d28b654381c6db21252c643b0baa44c94119 monoyou-helius-amethyst.colorscheme
404ffd371ea8d653b72df4e7f850d9d9d35ca6ac719cf37bb428d72982bff4f3 monoyou-helius-cobalt.colorscheme
64e851335828897693cf23be9e9097f1b993567e886c643a1c84c4fdf841922b monoyou-helius-copper.colorscheme
403248f58d5d0f169adbbcb3272f80c9691e889e24093487f463586260e958cf monoyou-helius-crimson.colorscheme
5dc77f10ed626f40a7bdd983576324d19591b5cc2f22d8f465b71ebe26f42c15 monoyou-helius-lagoon.colorscheme
e150ad3e112c4ae35b62cf016604d7c1ebaa7658f858aa8486cecac6acf3eaac monoyou-helius-pine.colorscheme
52a484fdaa120afcf1d015969e3ac345c8d410e6e1324e417ccfe31ac267949b monoyou-helius-rose.colorscheme
0ebf5907ba3a3d347877633b266282979e54d94fe83f88170aff44a5c7c67b53 monoyou-helius-slate.colorscheme
b2b0085be09b4f9c04bf7564a96c022b3a2615afbee8105c06c146533d687390 monoyou-luna-amber.colorscheme
cb441ccb998df34643b78fdfd51fb58b377799e620a892f77d2a9b21f52e87ae monoyou-luna-amethyst.colorscheme
d1f12e5c8651b4fe5398e51affa7c2e0ec9ec7a21bc4ab0972b498cdca6b2fd3 monoyou-luna-cobalt.colorscheme
c52ccbab8a1922f8c8452faed1e6f36dc6f74dd3af0f2c8920afd87da3482568 monoyou-luna-copper.colorscheme
5980e3270cd4e22247d8e1569d53e2f38df1b99ec57c2158043d6685005ee7f8 monoyou-luna-crimson.colorscheme
621f40b0e8114e8109c5cd26af31b640f0b58a97168a982a311939f51f3bd6d1 monoyou-luna-lagoon.colorscheme
a900ff3b35bd8d1a9474e659afc8261a41e5df2c46b64e015b0d5c7b5092f57e monoyou-luna-pine.colorscheme
2caa0466574072e5d05345a47bb484689132d17229de87bd9dc5213c20ee972c monoyou-luna-rose.colorscheme
d67a157f98851184c5d36d12b4c8bf54c9882a4966a0626b1d193fa637468205 monoyou-luna-slate.colorscheme
bfcef96513baa073e2743d40e22e7b80a7caae2b99e6bbfed1c25773a938886f monoyou-helius-amber-semantic.colorscheme
45fc1278ace95dc880d2edb7442dc2f51a7b1204f774f7e7a7002b562757ec46 monoyou-helius-amethyst-semantic.colorscheme
ffb72f78cd50c3e1db9fe832b28be1a86efb112c7b14efafb99c04edf5ed2572 monoyou-helius-cobalt-semantic.colorscheme
d3318496421ade11f5c4966f13151c32f4cdd6ed5764491ffee4c48907ae2711 monoyou-helius-copper-semantic.colorscheme
3f272af9d7282a6b8d2bf135fbc42a48413fe4910295ca667ea52031faa799b8 monoyou-helius-crimson-semantic.colorscheme
8d48ff0599e4350cb2dcdf228f39d74491286c392551f6378aa9b21f54d2c5b2 monoyou-helius-lagoon-semantic.colorscheme
28cc18044999f680b293c552f3424ff07f5ef1e39c42b5175b92187f473d464b monoyou-helius-pine-semantic.colorscheme
aadedda4724be07deabaa385916a2d2a044127e4282ee52c0eb3996c35192d62 monoyou-helius-rose-semantic.colorscheme
2ff818a6a3b82e3d698ee4d69d0c30e2115b6427bc4458605bc707f208e094f4 monoyou-helius-slate-semantic.colorscheme
8cf3b4e976b9c20e54e85810330d9cd42fe10ebd55a832be61fab359a3d5b6c6 monoyou-luna-amber-semantic.colorscheme
cdcca5a66982c54328a0d36ff9d11d22f1e62f7dba08fb834bfe7eed005f1e4d monoyou-luna-amethyst-semantic.colorscheme
53334c3d0a447db639dc81b8526ec2eb5557705f5ea17dab0362408adb46ae94 monoyou-luna-cobalt-semantic.colorscheme
ee5b81b2161fad6b4eca630a3b153da4c170a65875644134d281ba7395c1cf60 monoyou-luna-copper-semantic.colorscheme
8a756d157ab4c856f5a5870d21ee59b5045c5e84fe662cac9ea85570e9eb289e monoyou-luna-crimson-semantic.colorscheme
1a3c43cc886a2fdecf858b766d10b7701c26073da39e756365c28577e500b366 monoyou-luna-lagoon-semantic.colorscheme
6c86e6cccc3ba96e4bdfd9ae16b75612b5c52034a062e6be24de5b006c4c117a monoyou-luna-pine-semantic.colorscheme
3f82c76e4b13c322b48db508665e77694d094647199cde052d9dde9ab59b0b7f monoyou-luna-rose-semantic.colorscheme
a398a8ba77267a48b763e85ec0da28bb06b422bf06726b276ad0b64490b4b6fb monoyou-luna-slate-semantic.colorscheme
CHECKSUMS
}

choose_interactive() {
    local menu_fd choice
    if ! { exec {menu_fd}<>/dev/tty; } 2>/dev/null; then
        printf 'Interactive installation requires a terminal. Use the command-line options instead.\n' >&2
        return 2
    fi
    if [[ $schemes == true && $theme_selected == false ]]; then
        while true; do
            printf '\nTheme: [1] Helius  [2] Luna  [3] Both (default)\n> ' >&"$menu_fd"
            read -r -u "$menu_fd" choice || return 2
            case $choice in 1) theme=helius; break;; 2) theme=luna; break;; ''|3) theme=all; break;; *) printf 'Invalid choice.\n' >&"$menu_fd";; esac
        done
    fi
    if [[ $schemes == true && $color_selected == false ]]; then
        while true; do
            printf '\nColor: [0] All (default)  [1] Amber  [2] Amethyst  [3] Cobalt\n       [4] Copper  [5] Crimson  [6] Lagoon  [7] Pine  [8] Rose  [9] Slate\n> ' >&"$menu_fd"
            read -r -u "$menu_fd" choice || return 2
            case $choice in ''|0) color=all; break;; [1-9]) color=${families[choice-1]}; break;; *) printf 'Invalid choice.\n' >&"$menu_fd";; esac
        done
    fi
    if [[ $konsole_selected == false && $target != style ]]; then
        while true; do
            printf '\nKonsole color scheme (optional):\n  [1] Monochromatic: ANSI colors follow the selected hue.\n  [2] Semantic: distinct colors for ANSI red, green, yellow, blue, magenta and cyan.\n  [3] Skip Konsole (default).\n> ' >&"$menu_fd"
            read -r -u "$menu_fd" choice || return 2
            case $choice in 1) konsole=monochromatic; break;; 2) konsole=semantic; break;; ''|3) konsole=none; break;; *) printf 'Invalid choice.\n' >&"$menu_fd";; esac
        done
    fi
    exec {menu_fd}>&-
}

main() {
    local theme=all color=all schemes=true style=true target=all konsole=none interactive=false
    local theme_selected=false color_selected=false konsole_selected=false
    local work data release_tag unpacked mode family scheme layout method status digest filename suffix konsole_url
    local -A konsole_hashes=()
    local release_base="https://github.com/edwardzerov2/monoyou-plasma/releases"
    local -a families=(amber amethyst cobalt copper crimson lagoon pine rose slate)
    local -a modes=(helius luna) files=() expected=()
    while (( $# )); do
        case $1 in
            -t|--theme) (( $# >= 2 )) || { usage >&2; return 2; }; theme=${2,,}; theme_selected=true; shift ;;
            -c|--color) (( $# >= 2 )) || { usage >&2; return 2; }; color=${2,,}; color_selected=true; shift ;;
            -i|--interactive) interactive=true ;;
            --konsole) (( $# >= 2 )) || { usage >&2; return 2; }; konsole=${2,,}; konsole_selected=true; shift ;;
            --schemes-only) [[ $target == all || $target == schemes ]] || { usage >&2; return 2; }; target=schemes; style=false ;;
            --style-only) [[ $target == all || $target == style ]] || { usage >&2; return 2; }; target=style; schemes=false ;;
            -h|--help) usage; return ;;
            *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; return 2 ;;
        esac
        shift
    done
    case $konsole in none|monochromatic|semantic) ;; *) usage >&2; return 2;; esac
    if [[ $target == style && $konsole != none ]]; then
        printf 'Konsole schemes cannot be combined with --style-only.\n' >&2
        return 2
    fi
    if [[ $interactive == true ]]; then choose_interactive; fi
    case $theme in helius|luna) modes=("$theme");; all) ;; *) usage >&2; return 2;; esac
    case $color in amber|amethyst|cobalt|copper|crimson|lagoon|pine|rose|slate|all) ;; *) usage >&2; return 2;; esac
    if [[ $style == true && $schemes == false && ( $theme != all || $color != all ) ]]; then
        printf 'Color filters do not apply to the shared Plasma Style.\n' >&2
        return 2
    fi
    if ! python3 -c 'import hashlib,tarfile; assert hasattr(tarfile, "data_filter") and hasattr(hashlib, "file_digest")' 2>/dev/null; then
        printf 'Python 3.12+ (or Python with tarfile extraction filters and file_digest) is required.\n' >&2
        return 1
    fi
    data=${XDG_DATA_HOME:-}
    [[ $data == /* ]] || data=$HOME/.local/share
    work=$(mktemp -d)
    trap "rm -rf -- $(printf '%q' "$work")" EXIT
    trap 'exit 1' HUP INT TERM

    # Current paired releases expose an explicit checksum manifest. Avoid the
    # unauthenticated API (which can be rate limited or return stale metadata).
    # Only a confirmed HTTP 404 permits checking for the old mode layout.
    if status=$(download "$release_base/latest/download/SHA256SUMS" "$work/SHA256SUMS" -w '%{http_code}'); then
        package_tool manifest "$work/SHA256SUMS" "${families[@]}"
        method=manifest
        release_tag="latest stable release"
        layout=paired
    elif [[ $status == 404 ]]; then
        method=api
        download 'https://api.github.com/repos/edwardzerov2/monoyou-plasma/releases/latest' "$work/release.json"
        release_tag=$(package_tool release "$work/release.json")
        layout=$(package_tool layout "$work/release.json" "${families[@]}")
        if [[ $layout != legacy ]]; then
            printf 'Paired Plasma release checksum manifest unavailable.\n' >&2
            return 1
        fi
    else
        printf 'Could not download the release checksum manifest (HTTP %s).\n' "$status" >&2
        return 1
    fi
    if [[ $schemes == true ]]; then
        if [[ $layout == paired ]]; then
            for family in "${families[@]}"; do
                [[ $color == all || $family == "$color" ]] || continue
                fetch_package "monoyou-plasma-$family.tar.gz"
                package_tool schemes "$unpacked" "monoyou-helius-$family.colors" "monoyou-luna-$family.colors"
                for mode in "${modes[@]}"; do
                    scheme="monoyou-$mode-$family.colors"
                    files+=("$unpacked/$scheme" "$data/color-schemes/$scheme")
                done
            done
        else
            # Continue to support the published 2.0.0 mode archives until
            # a paired release is published; never silently use partial assets.
            for mode in "${modes[@]}"; do
                fetch_package "monoyou-plasma-$mode.tar.gz"
                expected=()
                for family in "${families[@]}"; do expected+=("monoyou-$mode-$family.colors"); done
                package_tool schemes "$unpacked" "${expected[@]}"
                for family in "${families[@]}"; do
                    [[ $color == all || $family == "$color" ]] || continue
                    scheme="monoyou-$mode-$family.colors"
                    files+=("$unpacked/$scheme" "$data/color-schemes/$scheme")
                done
            done
        fi
    fi
    if [[ $style == true ]]; then
        fetch_package monoyou-plasma-style.tar.gz
        package_tool style "$unpacked"
        files+=("$unpacked/monoyou" "$data/plasma/desktoptheme/monoyou")
    fi
    if [[ $konsole != none ]]; then
        konsole_url="https://raw.githubusercontent.com/edwardzerov2/monoyou-themes/4d83be11d6841de6ca80115b6024c3dab7c3aba7/apps/terminals/konsole/$konsole"
        while read -r digest filename; do konsole_hashes[$filename]=$digest; done < <(konsole_checksums)
        suffix=
        [[ $konsole == semantic ]] && suffix=-semantic
        mkdir -- "$work/konsole"
        for family in "${families[@]}"; do
            [[ $color == all || $family == "$color" ]] || continue
            for mode in "${modes[@]}"; do
                scheme="monoyou-$mode-$family$suffix.colorscheme"
                download "$konsole_url/$scheme" "$work/konsole/$scheme"
                package_tool verify-file "$work/konsole/$scheme" "${konsole_hashes[$scheme]}"
                files+=("$work/konsole/$scheme" "$data/konsole/$scheme")
            done
        done
    fi
    package_tool install "${files[@]}"
    printf 'Installed MonoYou Plasma %s. Select the components in System Settings.\n' "$release_tag"
    if [[ $konsole != none ]]; then
        printf 'Installed Konsole %s color schemes. Choose a scheme in Konsole Profile Appearance.\n' "$konsole"
    fi
}

main "$@"
