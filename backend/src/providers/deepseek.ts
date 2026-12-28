import { config } from '../config.js';
import type { ChatTurnHistoryItem, ProviderResponseRaw } from '../types.js';
import { buildDemoResponse } from './demo.js';

const SYSTEM_PROMPT =
  'Du bist ein analytischer KI-Assistent. Antworte klar, faktisch fundiert, strukturiert und auf Deutsch (außer der Nutzer fragt in einer anderen Sprache).';

export async function callDeepSeek(
  prompt: string,
  history: ChatTurnHistoryItem[]
): Promise<ProviderResponseRaw> {
  const started = Date.now();
  if (!config.deepseek.apiKey) {
    return buildDemoResponse('deepseek', prompt, started);
  }

  try {
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), 35000);
    const messages = [
      { role: 'system', content: SYSTEM_PROMPT },
      ...history.slice(-8).map((h) => ({ role: h.role, content: h.content })),
      { role: 'user', content: prompt },
    ];

    const resp = await fetch(config.deepseek.url, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${config.deepseek.apiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        model: config.deepseek.model,
        messages,
        temperature: 0.3,
      }),
      signal: controller.signal,
    });
    clearTimeout(timeout);

    if (!resp.ok) {
      throw new Error(`DeepSeek HTTP ${resp.status}`);
    }
    const data = (await resp.json()) as {
      choices?: Array<{ message?: { content?: string } }>;
    };
    const text = data.choices?.[0]?.message?.content?.trim() || '';
    if (!text) throw new Error('Leere Antwort von DeepSeek');

    return {
      providerId: 'deepseek',
      providerName: 'DeepSeek',
      model: config.deepseek.model,
      text,
      latencyMs: Date.now() - started,
      mode: 'live',
      ok: true,
    };
  } catch (err) {
    return {
      providerId: 'deepseek',
      providerName: 'DeepSeek',
      model: config.deepseek.model,
      text: '',
      latencyMs: Date.now() - started,
      mode: 'live',
      ok: false,
      error: err instanceof Error ? err.message : 'Unbekannter Fehler',
    };
  }
}
