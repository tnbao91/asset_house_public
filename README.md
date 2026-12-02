# Asset House — website, downloads and feedback

Public home of [Asset House](https://tnbao91.github.io/asset_house_public/): the landing page, installers (GitHub Releases), changelog and issue tracker. The app's source code is not in this repository. The app source and the distribution and payment plan live in the private app repository (`docs/DISTRIBUTION.md` there), which is the source of truth. The feed, installer names and issue form here are contracts with the app, so change them together with that document.

- **Download:** https://tnbao91.github.io/asset_house_public/download/
- **Report a bug or request a feature:** [Issues](https://github.com/tnbao91/asset_house_public/issues/new/choose)

## Site development

The site is an [Astro](https://astro.build) static site in `site/`, deployed to GitHub Pages by `.github/workflows/pages.yml` on every push to `main`.

```sh
cd site
npm ci
npm run dev      # http://localhost:4321/asset_house_public/
npm run build    # output in site/dist
```

- Site-wide values (links, Pro status and pricing) live in `site/src/config.ts`.
- `site/public/latest.json` is the update feed. Download buttons read from it; they show "Coming soon" while `version` is `null`.
- `CHANGELOG.md` at the repository root is rendered at `/changelog/`.

## Publishing a release

1. In the app repository, tag the release on `main` and run its **Release** workflow with `create_draft`. It builds the installers and `SHA256SUMS.txt` into a draft release.
2. Write the user-facing release notes in a Markdown file.
3. From `main` in this repository, with a clean working tree:

```sh
scripts/publish-release.sh v1.0.0 --notes notes.md --dry-run   # download, verify and preview
scripts/publish-release.sh v1.0.0 --notes notes.md             # publish
```

The script verifies every installer against `SHA256SUMS.txt`, writes `site/public/latest.json`, replaces the `## Unreleased` section of `CHANGELOG.md` with the new release, builds the site, creates the public GitHub release with the installers, then commits and pushes so the site redeploys. Pass `--min-supported X.Y.Z` to raise the oldest version the app should accept, or `--from-dir <folder>` to use local files instead of the draft. See `scripts/publish-release.sh --help`.

## Demo media

Home page clips use `<Media name="...">` and show a labelled placeholder until the files exist in `site/public/media/`.

```sh
scripts/encode-media.sh recording.mov variants   # → variants.mp4, variants.webm, variants.webp (poster)
scripts/image-to-webp.sh before.png cutout-before   # stills for the before/after slider
```

Clip names, in page order: `agent`, `models`, `style`, `variants`, `organize`, `arrange`, `describe`, `editor`, `usecase-game`, `usecase-marketing`; slider stills: `cutout-before`, `cutout-after`. The hero is an animated component (`AgentDemo.astro`) and needs no clip. Requires `ffmpeg` and `cwebp` (`brew install ffmpeg webp`).
