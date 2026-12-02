// Models and tools supported by Asset House.
// Synced by hand from the app's studio/generation/model_catalog.py (and media tools) on 2026-12-02.
// Update this file when the app's catalog changes.

export type Group = { provider: string; models: string[] };

/** Use the personal plan you already pay for, through its own CLI. */
export const CLI_MODELS: Group[] = [
  { provider: 'OpenAI Codex CLI (ChatGPT plan)', models: ['GPT Image 2'] },
  { provider: 'Google Antigravity CLI', models: ['Nano Banana 2'] },
];

/** Bring your own API key. */
export const API_MODELS: Group[] = [
  {
    provider: 'OpenAI',
    models: ['GPT Image 2.6 Flare', 'GPT Image 2.6 Sunburst', 'GPT Image 2.5 Flare', 'GPT Image 2.5 Sunburst', 'GPT Image 2'],
  },
  { provider: 'Google AI Studio', models: ['Nano Banana Pro', 'Nano Banana 2.1', 'Nano Banana 2', 'Nano Banana 2 Lite'] },
  {
    provider: 'Black Forest Labs',
    models: ['FLUX 3 Image', 'FLUX 3 Image Klein', 'FLUX.2 Max', 'FLUX.2 Pro', 'FLUX.2 Flex', 'FLUX.2 Klein 9B', 'FLUX.2 Klein 4B'],
  },
  {
    provider: 'BytePlus ModelArk',
    models: ['Seedream 5.5', 'Seedream 5.0 Pro', 'Seedream 5.0 Flash', 'Seedream 5.0 Lite', 'Seedream 4.5', 'Seedream 4.0'],
  },
];

/** Runs on your own machine (image generation on Apple Silicon via MFLUX). */
export const LOCAL_MODELS: Group[] = [
  {
    provider: 'Image generation · Apple Silicon',
    models: ['FLUX 3 Image Klein (4-bit)', 'FLUX.2 Klein 4B (4-bit)', 'FLUX.2 Klein 4B (8-bit)'],
  },
  { provider: 'Background removal', models: ['BiRefNet Lite', 'U²-Net'] },
  { provider: 'Upscaling', models: ['Real-ESRGAN'] },
];

/** Video models already wired up in the app; marketed as coming soon. */
export const VIDEO_MODELS: Group[] = [
  { provider: 'BytePlus ModelArk', models: ['Seedance 2.5', 'Seedance 2.5 Flash', 'Seedance 2.0', 'Seedance 2.0 Fast', 'Seedance 2.0 Mini'] },
  { provider: 'MiniMax', models: ['MiniMax H3 (7 tiers)'] },
];

/** Agents the app can set up for Agent CLI (Settings → Agent). */
export const AGENTS = ['Claude Code', 'OpenAI Codex CLI', 'Google Antigravity CLI', 'Grok Build', 'Qwen Code', 'Kimi Code CLI'];

const count = (groups: Group[]) => groups.reduce((n, g) => n + g.models.length, 0);
export const IMAGE_MODEL_COUNT = count(CLI_MODELS) + count(API_MODELS) + count(LOCAL_MODELS.slice(0, 1));
