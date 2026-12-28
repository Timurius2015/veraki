import { config } from '../config.js';
import type { ChatTurnHistoryItem, ProviderResponseRaw } from '../types.js';
import { buildDemoResponse } from './demo.js';

const SYSTEM_PROMPT =
  'Du bist ein präziser, zuverlässiger KI-Assistent. Antworte sachlich, gut gegliedert und in korrektem Deutsch (außer der Nutzer fragt in einer anderen Sprache).';

export async function callClaude(
  prompt: string,
  history: ChatTurnHistoryItem[]
): Promise<ProviderResponseRaw> {
  const started = Date.now();
  if (!config.anthropic.apiKey) {
    return buildDemoResponse('claude', prompt, started);
  }

  try {
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), 35000);
    const messages = [
      ...history.slice(-8).map((h) => ({ role: h.role, content: h.content })),
      { role: 'user', content: prompt },
    ];

    const resp = await fetch(config.anthropic.url, {
      method: 'POST',
      headers: {
        'x-api-key': config.anthropic.apiKey,
        'anthropic-version': '2023-06-01',
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        model: config.anthropic.model,
        max_tokens: 1400,
        system: SYSTEM_PROMPT,
        messages,
      }),
      signal: controller.signal,
    });
    clearTimeout(timeout);

    if (!resp.ok) {
      throw new Error(`Anthropic HTTP ${resp.status}`);
    }
    const data = (await resp.json()) as {
      content?: Array<{ type: string; text?: string }>;
    };
    const text =
      data.content
        ?.filter((c) => c.type === 'text' && c.text)
        .map((c) => c.text)
        .join('\n')
        .trim() || '';
    if (!text) throw new Error('Leere Antwort von Claude');

    return {
      providerId: 'claude',
      providerName: 'Claude',
      model: config.anthropic.model,
      text,
      latencyMs: Date.now() - started,
      mode: 'live',
      ok: true,
    };
  } catch (err) {
    return {
      providerId: 'claude',
      providerName: 'Claude',
      model: config.anthropic.model,
      text: '',
      latencyMs: Date.now() - started,
      mode: 'live',
      ok: false,
      error: err instanceof Error ? err.message : 'Unbekannter Fehler',
    };
  }
}
