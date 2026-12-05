#!/usr/bin/env bash
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if python3 -c 'import PIL' >/dev/null 2>&1; then
	exec python3 "$HERE/sprite_forge.py" "$@"
fi

if command -v uv >/dev/null 2>&1; then
	UV_CACHE_DIR="${UV_CACHE_DIR:-$HOME/.cache/uv}"
	if ! mkdir -p "$UV_CACHE_DIR" 2>/dev/null; then
		UV_CACHE_DIR="${TMPDIR:-/tmp}/spriteforge-uv-cache"
		mkdir -p "$UV_CACHE_DIR"
	fi
	export UV_CACHE_DIR
	exec uv run --with pillow python3 "$HERE/sprite_forge.py" "$@"
fi

echo "Pillow is required for sprite ingestion." >&2
echo "Install it with: python3 -m pip install pillow" >&2
exit 1
