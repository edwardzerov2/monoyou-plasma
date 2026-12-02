#!/usr/bin/env bash
set -euo pipefail

usage() {
    printf 'Usage: %s [-t|--theme cold|neutral|warm|all]\n' "${0##*/}"
}

variant=all
if (( $# )); then
    case $1 in
        -t|--theme)
            if (( $# != 2 )); then
                usage >&2
                exit 2
            fi
            variant=${2,,}
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            usage >&2
            exit 2
            ;;
    esac
fi

project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
data_dir=${XDG_DATA_HOME:-}
[[ $data_dir == /* ]] || data_dir=$HOME/.local/share

build_dir=$(mktemp -d)
trap 'rm -rf -- "$build_dir"' EXIT
generated=$(python3 "$project_dir/build.py" --variant "$variant" --output "$build_dir")
mapfile -t schemes <<< "$generated"
install -Dm644 -t "$data_dir/color-schemes" -- "${schemes[@]}"

style_dir=$data_dir/plasma/desktoptheme/monoyou
mkdir -p -- "$style_dir"
cp -aT -- "$project_dir/plasma/monoyou" "$style_dir"

printf 'Installed MonoYou Plasma Style and color schemes in %s.\n' "$data_dir"
