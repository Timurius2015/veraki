import dotenv from 'dotenv';
import crypto from 'node:crypto';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

dotenv.config();

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, '..');

function resolvePath(input: string | undefined, fallbackRelative: string): string {
  if (!input || !input.trim()) return path.resolve(rootDir, fallbackRelative);
  return path.isAbsolute(input) ? input : path.resolve(rootDir, input);
}

const ephemeralSecret = crypto.randomBytes(48).toString('hex');

export type ProviderId = 'lovable' | 'chatgpt' | 'claude' | 'deepseek';

export const ALL_PROVIDER_IDS: ProviderId[] = ['lovable', 'chatgpt', 'claude', 'deepseek'];

export interface ProviderMeta {
  id: ProviderId;
  name: string;
  vendor: string;
  model: string;
  configured: boolean;
  accentHex: string;
  description: string;
}

export const config = {
  port: Number.parseInt(process.env.PORT ?? '3001', 10),
  host: process.env.HOST ?? '0.0.0.0',
  nodeEnv: process.env.NODE_ENV ?? 'development',
  jwtSecret: process.env.JWT_SECRET?.trim() || ephemeralSecret,
  databasePath: resolvePath(process.env.DATABASE_PATH, './data/veraki.sqlite'),
  serveWeb: (process.env.SERVE_WEB ?? 'true').toLowerCase() !== 'false',
  webBuildDir: resolvePath(process.env.WEB_BUILD_DIR, '../app/build/web'),

  openai: {
    apiKey: process.env.OPENAI_API_KEY?.trim() || '',
    model: process.env.OPENAI_MODEL?.trim() || 'gpt-4o-mini',
    url: process.env.OPENAI_API_URL?.trim() || 'https://api.openai.com/v1/chat/completions',
  },
  anthropic: {
    apiKey: process.env.ANTHROPIC_API_KEY?.trim() || '',
    model: process.env.ANTHROPIC_MODEL?.trim() || 'claude-3-5-sonnet-latest',
    url: process.env.ANTHROPIC_API_URL?.trim() || 'https://api.anthropic.com/v1/messages',
  },
  deepseek: {
    apiKey: process.env.DEEPSEEK_API_KEY?.trim() || '',
    model: process.env.DEEPSEEK_MODEL?.trim() || 'deepseek-chat',
    url: process.env.DEEPSEEK_API_URL?.trim() || 'https://api.deepseek.com/v1/chat/completions',
  },
  lovable: {
    apiKey: process.env.LOVABLE_API_KEY?.trim() || '',
    model: process.env.LOVABLE_MODEL?.trim() || 'google/gemini-2.5-flash',
    url: process.env.LOVABLE_API_URL?.trim() || 'https://ai.gateway.lovable.dev/v1/chat/completions',
  },
  languagetool: {
    url: process.env.LANGUAGETOOL_URL?.trim() || '',
  },
  oauth: {
    googleClientId: process.env.GOOGLE_CLIENT_ID?.trim() || '',
    facebookAppId: process.env.FACEBOOK_APP_ID?.trim() || '',
    facebookAppSecret: process.env.FACEBOOK_APP_SECRET?.trim() || '',
  },
  sms: {
    twilioSid: process.env.TWILIO_ACCOUNT_SID?.trim() || '',
    twilioToken: process.env.TWILIO_AUTH_TOKEN?.trim() || '',
    twilioFrom: process.env.TWILIO_FROM_NUMBER?.trim() || '',
  },
};

export function getProviderCatalog(): ProviderMeta[] {
  return [
    {
      id: 'lovable',
      name: 'Lovable AI',
      vendor: 'Lovable Gateway',
      model: config.lovable.model,
      configured: Boolean(config.lovable.apiKey),
      accentHex: '#D95F43',
      description: 'Schnelle, strukturierte Antworten für Alltag, Planung und Code.',
    },
    {
      id: 'chatgpt',
      name: 'ChatGPT',
      vendor: 'OpenAI',
      model: config.openai.model,
      configured: Boolean(config.openai.apiKey),
      accentHex: '#1E7E6C',
      description: 'Ausgewogene Erklärungen und starkes Allgemeinwissen.',
    },
    {
      id: 'claude',
      name: 'Claude',
      vendor: 'Anthropic',
      model: config.anthropic.model,
      configured: Boolean(config.anthropic.apiKey),
      accentHex: '#C47B3B',
      description: 'Präzise Formulierungen, logische Tiefe und hohe Verlässlichkeit.',
    },
    {
      id: 'deepseek',
      name: 'DeepSeek',
      vendor: 'DeepSeek',
      model: config.deepseek.model,
      configured: Boolean(config.deepseek.apiKey),
      accentHex: '#2B629E',
      description: 'Stark bei Analysen, Mathematik und technischer Detailtiefe.',
    },
  ];
}

export function getAuthProviderStatus() {
  return {
    email: { enabled: true, mode: 'live' as const },
    phone: {
      enabled: true,
      mode:
        config.sms.twilioSid && config.sms.twilioToken && config.sms.twilioFrom
          ? ('live' as const)
          : ('demo' as const),
    },
    google: {
      enabled: true,
      mode: config.oauth.googleClientId ? ('live' as const) : ('demo' as const),
      clientId: config.oauth.googleClientId || null,
    },
    facebook: {
      enabled: true,
      mode:
        config.oauth.facebookAppId && config.oauth.facebookAppSecret
          ? ('live' as const)
          : ('demo' as const),
      appId: config.oauth.facebookAppId || null,
    },
  };
}
