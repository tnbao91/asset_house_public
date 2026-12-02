#!/usr/bin/env bash
# Publish an Asset House release built by the app repository.
#
#   scripts/publish-release.sh <vX.Y.Z> --notes <notes.md> [options]
#
# The app repository's Release workflow (run with create_draft) builds the installers and
# SHA256SUMS.txt into a draft release. This script:
#   1. downloads those files from the draft (or takes them from --from-dir),
#   2. verifies every installer against SHA256SUMS.txt,
#   3. writes site/public/latest.json and adds the release to CHANGELOG.md,
#   4. builds the site to catch mistakes,
#   5. creates the public GitHub release in this repository with the installers,
#   6. commits the site changes and pushes main, which deploys the site.
#
# Options:
#   --notes <file>          Markdown release notes for users (required). They go into
#                           CHANGELOG.md and the GitHub release. The "## Unreleased"
#                           section of CHANGELOG.md is replaced by the new release.
#   --min-supported <X.Y.Z> Oldest version the app should still accept without a strong
#                           update prompt. Defaults to the value already in latest.json.
#   --from-dir <dir>        Use installers and SHA256SUMS.txt from a local folder instead
#                           of downloading the draft release.
#   --dry-run               Download and verify, then print the new latest.json and
#                           changelog entry. Creates nothing and changes no files.
#
# Environment: SOURCE_REPO (default tnbao91/asset_house), PUBLIC_REPO (default
# tnbao91/asset_house_public), SITE_URL (default https://tnbao91.github.io/asset_house_public).
# Requires git, gh (signed in with access to SOURCE_REPO), jq, shasum or sha256sum, npm.
set -euo pipefail

SOURCE_REPO=${SOURCE_REPO:-tnbao91/asset_house}
PUBLIC_REPO=${PUBLIC_REPO:-tnbao91/asset_house_public}
SITE_URL=${SITE_URL:-https://tnbao91.github.io/asset_house_public}
PLATFORMS=(macos-arm64:dmg windows-x64:exe linux-x64:deb)
CHECKSUMS=SHA256SUMS.txt

die() { printf 'error: %s\n' "$*" >&2; exit 1; }
say() { printf '==> %s\n' "$*"; }
usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit "${1:-0}"; }

tag= notes= min_supported= from_dir= dry_run=false
while [[ $# -gt 0 ]]; do
  case $1 in
    --notes) notes=${2:?--notes needs a file}; shift 2 ;;
    --min-supported) min_supported=${2:?--min-supported needs a version}; shift 2 ;;
    --from-dir) from_dir=${2:?--from-dir needs a folder}; shift 2 ;;
    --dry-run) dry_run=true; shift ;;
    -h|--help) usage ;;
    -*) die "unknown option $1 (see --help)" ;;
    *) [[ -z $tag ]] || die "only one tag allowed"; tag=$1; shift ;;
  esac
done

semver='(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)'
[[ -n $tag ]] || usage 1
[[ $tag =~ ^v$semver$ ]] || die "tag must look like v1.2.3, got '$tag'"
version=${tag#v}
[[ -z $min_supported || $min_supported =~ ^$semver$ ]] || die "--min-supported must look like 1.2.3"
[[ -n $notes ]] || die "--notes <file> is required"
[[ -s $notes ]] || die "notes file '$notes' is missing or empty"
[[ -z $from_dir || -d $from_dir ]] || die "folder '$from_dir' does not exist"

for cmd in git jq npm; do command -v "$cmd" >/dev/null || die "$cmd is required"; done
if command -v sha256sum >/dev/null; then sha256() { sha256sum "$1" | cut -d' ' -f1; }
elif command -v shasum >/dev/null; then sha256() { shasum -a 256 "$1" | cut -d' ' -f1; }
else die "sha256sum or shasum is required"; fi
# gh is needed to download the draft and to publish; a dry run from a folder needs neither.
if [[ -z $from_dir || $dry_run == false ]]; then
  command -v gh >/dev/null || die "gh is required (brew install gh)"
fi

root=$(cd "$(dirname "$0")/.." && pwd)
feed="$root/site/public/latest.json"
changelog="$root/CHANGELOG.md"
cd "$root"

# 1 sorts after 2 → 1 if $1 > $2, 0 if equal, -1 if lower.
semver_cmp() {
  local IFS=. a b i
  read -r -a a <<< "$1"; read -r -a b <<< "$2"
  for i in 0 1 2; do
    ((a[i] > b[i])) && { echo 1; return; }
    ((a[i] < b[i])) && { echo -1; return; }
  done
  echo 0
}

current=$(jq -r '.version // empty' "$feed")
if [[ -n $current && $(semver_cmp "$version" "$current") != 1 ]]; then
  die "$tag is not newer than the published version $current"
fi
min_supported=${min_supported:-$(jq -r '.min_supported // empty' "$feed")}
if [[ -n $min_supported && $(semver_cmp "$min_supported" "$version") == 1 ]]; then
  die "--min-supported $min_supported is newer than $version"
fi

if [[ $dry_run == false ]]; then
  [[ $(git branch --show-current) == main ]] || die "switch to main first"
  [[ -z $(git status --porcelain) ]] || die "commit or stash local changes first"
  git fetch --quiet origin main
  [[ $(git rev-parse HEAD) == $(git rev-parse origin/main) ]] || die "main is not in sync with origin/main"
  if gh release view "$tag" -R "$PUBLIC_REPO" >/dev/null 2>&1; then
    die "$PUBLIC_REPO already has a release $tag"
  fi
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
assets="$work/assets"
mkdir -p "$assets"

names=()
for p in "${PLATFORMS[@]}"; do names+=("asset-house-$tag-${p%%:*}.${p##*:}"); done

# --- 1. Fetch -----------------------------------------------------------------------------
if [[ -n $from_dir ]]; then
  say "Using files from $from_dir"
  for name in "${names[@]}" "$CHECKSUMS"; do
    [[ -s "$from_dir/$name" ]] || die "missing $from_dir/$name"
    cp "$from_dir/$name" "$assets/"
  done
else
  say "Downloading $tag from $SOURCE_REPO"
  # The releases list includes drafts, which the tag lookup does not.
  release=$(gh api --paginate "repos/$SOURCE_REPO/releases?per_page=100" \
    --jq ".[] | select(.tag_name == \"$tag\") | {draft, assets: [.assets[] | {id, name}]}")
  release=${release%%$'\n'*}
  [[ -n $release ]] || die "$SOURCE_REPO has no release or draft for $tag. Run its Release workflow with create_draft."
  for name in "${names[@]}" "$CHECKSUMS"; do
    id=$(jq -r --arg n "$name" '.assets[] | select(.name == $n) | .id' <<< "$release")
    [[ -n $id ]] || die "the $tag release in $SOURCE_REPO has no $name"
    printf '    %s\n' "$name"
    gh api -H 'Accept: application/octet-stream' "repos/$SOURCE_REPO/releases/assets/$id" > "$assets/$name"
  done
fi

# --- 2. Verify ----------------------------------------------------------------------------
say "Verifying checksums"
downloads='{}'
for p in "${PLATFORMS[@]}"; do
  platform=${p%%:*}
  name="asset-house-$tag-$platform.${p##*:}"
  expected=$(awk -v n="$name" '{f=$2; sub(/^\*/, "", f)} f == n {print $1}' "$assets/$CHECKSUMS")
  [[ $expected =~ ^[0-9a-f]{64}$ ]] || die "$CHECKSUMS has no valid entry for $name"
  actual=$(sha256 "$assets/$name")
  [[ $actual == "$expected" ]] || die "checksum mismatch for $name"
  printf '    ok  %s\n' "$name"
  downloads=$(jq -c --arg p "$platform" --arg u "https://github.com/$PUBLIC_REPO/releases/download/$tag/$name" \
    --arg s "$actual" '. + {($p): {url: $u, sha256: $s}}' <<< "$downloads")
done

# --- 3. Site files ------------------------------------------------------------------------
today=$(date -u +%F)
jq -n --arg v "$version" --arg d "$today" --arg n "$SITE_URL/changelog/#$tag" \
  --arg m "$min_supported" --argjson dl "$downloads" \
  '{version: $v, date: $d, notes_url: $n, min_supported: (if $m == "" then null else $m end), downloads: $dl}' \
  > "$work/latest.json"

# An explicit id keeps the anchor equal to the tag (a generated slug would drop the dots).
{
  printf '<h2 id="%s">%s</h2>\n\n' "$tag" "$tag"
  printf '_Released %s · [Download](%s/download/)_\n\n' "$today" "$SITE_URL"
  sed -e :a -e '/^\n*$/{$d;N;ba' -e '}' "$notes"
} > "$work/entry.md"

# Drop "## Unreleased" (heading up to the next h2), then insert the entry before the first
# remaining release, or at the end of the file.
awk -v entry="$work/entry.md" '
  function flush() { while ((getline line < entry) > 0) print line; close(entry); done = 1 }
  /^## Unreleased[[:space:]]*$/ { skip = 1; next }
  skip && /^(## |<h2)/ { skip = 0 }
  skip { next }
  !done && /^(## |<h2)/ { flush(); print ""; }
  { print }
  END { if (!done) { print ""; flush() } }
' "$changelog" | cat -s > "$work/CHANGELOG.md"

if [[ $dry_run == true ]]; then
  say "Dry run: latest.json would be"
  cat "$work/latest.json"
  say "Dry run: CHANGELOG.md changes"
  diff -u "$changelog" "$work/CHANGELOG.md" || true
  say "Dry run complete. Nothing was created or changed."
  exit 0
fi

restore() { git -C "$root" checkout -- "$feed" "$changelog" 2>/dev/null || true; }
trap 'restore; rm -rf "$work"' EXIT
cp "$work/latest.json" "$feed"
cp "$work/CHANGELOG.md" "$changelog"

# --- 4. Build -----------------------------------------------------------------------------
say "Building the site"
[[ -d site/node_modules ]] || npm --prefix site ci --silent
npm --prefix site run build --silent >/dev/null

# --- 5. Public release --------------------------------------------------------------------
say "Creating the $tag release in $PUBLIC_REPO"
{
  cat "$notes"
  printf '\n---\n\n'
  printf 'Download the installer for your system below, or from %s/download/.\n' "$SITE_URL"
  printf 'The macOS installer is ad-hoc signed but not notarized, and the Windows installer is not signed. See %s/download/#install for how to open them, and check files against `%s`.\n' "$SITE_URL" "$CHECKSUMS"
} > "$work/release-notes.md"
files=()
for name in "${names[@]}" "$CHECKSUMS"; do files+=("$assets/$name"); done
gh release create "$tag" "${files[@]}" -R "$PUBLIC_REPO" --target main \
  --title "Asset House $tag" --notes-file "$work/release-notes.md"

# --- 6. Commit and deploy -----------------------------------------------------------------
say "Committing and pushing the site update"
git add "$feed" "$changelog"
git commit --quiet -m "Release $tag"
trap 'rm -rf "$work"' EXIT
git push --quiet origin main || die "the release is published but the push failed; run: git push origin main"
say "Done. $tag is on GitHub Releases; the site deploys in a minute or two."
