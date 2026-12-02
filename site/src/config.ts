// Single place for every value that changes over time.
export const SITE = {
  name: 'Asset House',
  tagline: 'The AI asset studio for games, marketing and every creative team',
  description:
    'Asset House is an AI asset studio for games, marketing and every creative team. Generate, edit and organize 2D assets on one infinite canvas with the models you already have. 3D and video coming soon.',
  owner: 'tnbao91',
  repo: 'asset_house_public',
};

export const REPO_URL = `https://github.com/${SITE.owner}/${SITE.repo}`;
export const ISSUES = {
  bug: `${REPO_URL}/issues/new?template=bug_report.yml`,
  feature: `${REPO_URL}/issues/new?template=feature_request.yml`,
  feedback: `${REPO_URL}/issues/new?template=feedback.yml`,
  all: `${REPO_URL}/issues`,
};

// Pro tier. Payment is not set up yet, so Pro shows as "coming soon".
export const PRO = {
  available: false,
  // Kept for later; not shown while `available` is false.
  minPrice: 19.99,
  suggestedPrice: 59.99,
  devices: 2,
};

/** Prefix a site path with the GitHub Pages base path. */
export const url = (path = '') =>
  `${import.meta.env.BASE_URL.replace(/\/$/, '')}/${path.replace(/^\//, '')}`;
