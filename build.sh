#!/usr/bin/env bash
# Compatibility entry point. Use setup.sh for installation from source.
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
exec bash "$root/setup.sh" "$@"
