#!/usr/bin/env bash
# Keep the entry point last so an incomplete curl download cannot start an install.
set -euo pipefail

usage() {
    printf '%s\n' \
        'Usage: bash install.sh [-t|--theme helius|luna|all] [-c|--color COLOR|all]' \
        '                       [--schemes-only | --style-only]' \
        'Install MonoYou Plasma 2.x from its stable release packages.' \
        'Colors: amber, amethyst, cobalt, copper, crimson, lagoon, pine, rose, slate.' \
        'Defaults: all 18 color schemes and the shared Plasma Style.'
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

main() {
    local theme=all color=all schemes=true style=true target=all
    local work data release_tag unpacked mode family scheme layout method status
    local release_base="https://github.com/edwardzerov2/monoyou-plasma/releases"
    local -a families=(amber amethyst cobalt copper crimson lagoon pine rose slate)
    local -a modes=(helius luna) files=() expected=()
    while (( $# )); do
        case $1 in
            -t|--theme) (( $# >= 2 )) || { usage >&2; return 2; }; theme=${2,,}; shift ;;
            -c|--color) (( $# >= 2 )) || { usage >&2; return 2; }; color=${2,,}; shift ;;
            --schemes-only) [[ $target == all || $target == schemes ]] || { usage >&2; return 2; }; target=schemes; style=false ;;
            --style-only) [[ $target == all || $target == style ]] || { usage >&2; return 2; }; target=style; schemes=false ;;
            -h|--help) usage; return ;;
            *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; return 2 ;;
        esac
        shift
    done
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
    package_tool install "${files[@]}"
    printf 'Installed MonoYou Plasma %s. Select the components in System Settings.\n' "$release_tag"
}

main "$@"
