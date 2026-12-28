import { config } from '../config.js';
import type { ChatTurnHistoryItem, ProviderResponseRaw } from '../types.js';
import { buildDemoResponse } from './demo.js';

const SYSTEM_PROMPT =
  'Du bist ein präziser, hilfreicher KI-Assistent. Antworte klar, strukturiert und auf Deutsch (außer der Nutzer fragt in einer anderen Sprache).';

export async function callChatGPT(
  prompt: string,
  history: ChatTurnHistoryItem[]
): Promise<ProviderResponseRaw> {
  const started = Date.now();
  if (!config.openai.apiKey) {
    return buildDemoResponse('chatgpt', prompt, started);
  }

  try {
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), 35000);
    const messages = [
      { role: 'system', content: SYSTEM_PROMPT },
      ...history.slice(-8).map((h) => ({ role: h.role, content: h.content })),
      { role: 'user', content: prompt },
    ];

    const resp = await fetch(config.openai.url, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${config.openai.apiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        model: config.openai.model,
        messages,
        temperature: 0.4,
      }),
      signal: controller.signal,
    });
    clearTimeout(timeout);

    if (!resp.ok) {
      throw new Error(`OpenAI HTTP ${resp.status}`);
    }
    const data = (await resp.json()) as {
      choices?: Array<{ message?: { content?: string } }>;
    };
    const text = data.choices?.[0]?.message?.content?.trim() || '';
    if (!text) throw new Error('Leere Antwort von ChatGPT');

    return {
      providerId: 'chatgpt',
      providerName: 'ChatGPT',
      model: config.openai.model,
      text,
      latencyMs: Date.now() - started,
      mode: 'live',
      ok: true,
    };
  } catch (err) {
    return {
      providerId: 'chatgpt',
      providerName: 'ChatGPT',
      model: config.openai.model,
      text: '',
      latencyMs: Date.now() - started,
      mode: 'live',
      ok: false,
      error: err instanceof Error ? err.message : 'Unbekannter Fehler',
    };
  }
}
