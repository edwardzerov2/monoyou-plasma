#!/usr/bin/env bash
set -euo pipefail

usage() {
    printf '%s\n' \
        "Usage: ${0##*/} [-t|--theme helius|luna|all] [-c|--color COLOR|all]" \
        'Colors: amber, amethyst, cobalt, copper, crimson, lagoon, pine, rose, slate.' \
        'The default is all 18 combinations.'
}

theme=all
color=all
while (( $# )); do
    case $1 in
        -t|--theme)
            if (( $# < 2 )); then usage >&2; exit 2; fi
            theme=${2,,}
            shift
            ;;
        -c|--color)
            if (( $# < 2 )); then usage >&2; exit 2; fi
            color=${2,,}
            shift
            ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
    shift
done

project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
data_dir=${XDG_DATA_HOME:-}
[[ $data_dir == /* ]] || data_dir=$HOME/.local/share

build_dir=$(mktemp -d)
trap 'rm -rf -- "$build_dir"' EXIT
generated=$(python3 "$project_dir/build.py" --theme "$theme" --color "$color" --output "$build_dir")
mapfile -t schemes <<< "$generated"
install -Dm644 -t "$data_dir/color-schemes" -- "${schemes[@]}"

style_dir=$data_dir/plasma/desktoptheme/monoyou
mkdir -p -- "$style_dir"
cp -aT -- "$project_dir/plasma/monoyou" "$style_dir"

printf 'Installed MonoYou Plasma Style and color schemes in %s.\n' "$data_dir"
