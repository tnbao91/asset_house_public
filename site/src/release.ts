import latest from '../public/latest.json';
import { REPO_URL } from './config';

export type PlatformId = 'macos-arm64' | 'windows-x64' | 'linux-x64';

export const PLATFORMS: {
  id: PlatformId;
  os: 'mac' | 'windows' | 'linux';
  name: string;
  detail: string;
  format: string;
}[] = [
  { id: 'macos-arm64', os: 'mac', name: 'macOS', detail: 'Apple Silicon (M1 or later)', format: '.dmg' },
  { id: 'windows-x64', os: 'windows', name: 'Windows', detail: '64-bit (x64)', format: '.exe' },
  { id: 'linux-x64', os: 'linux', name: 'Linux', detail: 'Debian / Ubuntu, x64', format: '.deb' },
];

type Feed = {
  version: string | null;
  date: string | null;
  downloads: Partial<Record<PlatformId, { url: string; sha256: string }>>;
};

const feed = latest as Feed;

export const RELEASE = {
  version: feed.version,
  date: feed.date,
  released: Boolean(feed.version),
  downloadUrl: (id: PlatformId) => feed.downloads?.[id]?.url ?? null,
  checksumsUrl: feed.version
    ? `${REPO_URL}/releases/download/v${feed.version}/SHA256SUMS.txt`
    : null,
  releasesUrl: `${REPO_URL}/releases`,
};
