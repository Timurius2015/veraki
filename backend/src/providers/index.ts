import type { ProviderId } from '../config.js';
import type { ChatTurnHistoryItem, ProviderResponseRaw } from '../types.js';
import { callClaude } from './anthropic.js';
import { callDeepSeek } from './deepseek.js';
import { callLovable } from './lovable.js';
import { callChatGPT } from './openai.js';

export async function queryProvidersInParallel(
  providerIds: ProviderId[],
  prompt: string,
  history: ChatTurnHistoryItem[]
): Promise<ProviderResponseRaw[]> {
  const uniqueIds = Array.from(new Set(providerIds));
  const tasks = uniqueIds.map((id) => {
    switch (id) {
      case 'lovable':
        return callLovable(prompt, history);
      case 'chatgpt':
        return callChatGPT(prompt, history);
      case 'claude':
        return callClaude(prompt, history);
      case 'deepseek':
        return callDeepSeek(prompt, history);
    }
  });

  const settled = await Promise.allSettled(tasks);
  return settled.map((result, idx) => {
    if (result.status === 'fulfilled') return result.value;
    const providerId = uniqueIds[idx];
    return {
      providerId,
      providerName: providerId,
      model: 'unknown',
      text: '',
      latencyMs: 0,
      mode: 'live',
      ok: false,
      error: result.reason instanceof Error ? result.reason.message : 'Anfrage fehlgeschlagen',
    };
  });
}
