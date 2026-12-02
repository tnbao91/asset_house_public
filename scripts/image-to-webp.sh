#!/usr/bin/env bash
# Convert a still (PNG/JPG, transparency kept) to WebP for the site. Keep inputs under ~1600 px wide.
#   scripts/image-to-webp.sh <input.png> <name>   → site/public/media/<name>.webp
# For the background-removal slider use names cutout-before and cutout-after.
set -euo pipefail
[[ $# -eq 2 ]] || { echo "usage: $0 <input> <name>" >&2; exit 1; }
command -v cwebp >/dev/null || { echo "cwebp is required (brew install webp)" >&2; exit 1; }
out="$(cd "$(dirname "$0")/.." && pwd)/site/public/media"
mkdir -p "$out"
cwebp -quiet -q 85 -alpha_q 100 -resize 0 0 "$1" -o "$out/$2.webp"
du -h "$out/$2.webp"
