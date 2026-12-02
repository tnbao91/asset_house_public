#!/usr/bin/env bash
# Turn a screen recording into web-ready demo files for the site.
#
#   scripts/encode-media.sh <input.mov|mp4> <name> [width]
#
# Writes site/public/media/<name>.mp4 (H.264), <name>.webm (VP9) and <name>.webp (poster).
# <name> must match a <Media name="..."> on the site, e.g. hero, variants, agent.
# Audio is removed; clips play muted and loop. Default width 1440 px, 30 fps.
set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "usage: $0 <input> <name> [width]" >&2
  exit 1
fi
command -v ffmpeg >/dev/null || { echo "ffmpeg is required (brew install ffmpeg)" >&2; exit 1; }
command -v cwebp >/dev/null || { echo "cwebp is required (brew install webp)" >&2; exit 1; }

in=$1
name=$2
width=${3:-1440}
out="$(cd "$(dirname "$0")/.." && pwd)/site/public/media"
mkdir -p "$out"
vf="scale='min(${width},iw)':-2:flags=lanczos,fps=30"

ffmpeg -hide_banner -loglevel error -y -i "$in" -vf "$vf" -an \
  -c:v libx264 -preset slow -crf 24 -pix_fmt yuv420p -movflags +faststart "$out/$name.mp4"
ffmpeg -hide_banner -loglevel error -y -i "$in" -vf "$vf" -an \
  -c:v libvpx-vp9 -crf 36 -b:v 0 -row-mt 1 "$out/$name.webm"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ffmpeg -hide_banner -loglevel error -y -i "$in" -vf "scale='min(${width},iw)':-2" -frames:v 1 "$tmp/poster.png"
cwebp -quiet -q 82 "$tmp/poster.png" -o "$out/$name.webp"

for f in "$out/$name".{mp4,webm,webp}; do
  printf '%8s  %s\n' "$(du -h "$f" | cut -f1)" "${f#"$out/"}"
done
echo "Keep each clip under ~5 MB. If it is larger, shorten it or pass a smaller width (e.g. 1280)."
