import { estimateSpellingIssueCount } from './proofreader.js';
import type { EvaluatedProviderRun, ProviderResponseRaw } from './types.js';

const STOP_WORDS = new Set([
  'und', 'oder', 'aber', 'dass', 'eine', 'einer', 'einem', 'einen', 'eines',
  'der', 'die', 'das', 'den', 'dem', 'des', 'ist', 'sind', 'war', 'wird',
  'werden', 'kann', 'können', 'mit', 'von', 'für', 'auf', 'aus', 'bei',
  'nach', 'über', 'unter', 'auch', 'noch', 'nicht', 'nur', 'wie', 'was',
  'wer', 'wenn', 'weil', 'als', 'sich', 'man', 'zum', 'zur', 'im', 'in',
  'es', 'er', 'sie', 'wir', 'ihr', 'du', 'ich', 'so', 'sehr', 'mehr', 'am',
  'um', 'zu', 'an', 'da', 'ja', 'nein', 'diese', 'dieser', 'dieses',
]);

function extractKeyTerms(text: string): Set<string> {
  const words = text
    .toLowerCase()
    .replace(/[^\p{L}\p{N}\s-]/gu, ' ')
    .split(/\s+/)
    .filter((w) => w.length >= 4 && !STOP_WORDS.has(w))
    .map((w) => (w.length >= 6 ? w.slice(0, 5) : w));
  return new Set(words);
}

function overlapCoefficient(a: Set<string>, b: Set<string>): number {
  if (a.size === 0 || b.size === 0) return 0;
  let intersection = 0;
  for (const term of a) {
    if (b.has(term)) intersection++;
  }
  const minSize = Math.min(a.size, b.size);
  return minSize === 0 ? 0 : intersection / minSize;
}

function scoreClarity(text: string): number {
  let score = 70;
  const trimmed = text.trim();
  if (trimmed.length >= 120) score += 8;
  if (trimmed.includes('\n\n')) score += 6;
  if (/^(\s*[-*•]|\s*\d+\.)\s+/m.test(trimmed)) score += 9;
  if (/^#{1,3}\s+/m.test(trimmed) || /\*\*[^*]+\*\*/.test(trimmed)) score += 5;

  // Penalize huge unbroken walls of text
  const longestParagraph = trimmed
    .split('\n\n')
    .reduce((max, p) => Math.max(max, p.length), 0);
  if (longestParagraph > 650) score -= 10;

  return Math.max(40, Math.min(99, score));
}

function scoreCompleteness(text: string, prompt: string, avgLength: number): number {
  const len = text.trim().length;
  const ratio = avgLength > 0 ? len / avgLength : 1;
  let score = 70;

  if (ratio >= 0.85 && ratio <= 1.45) score += 18;
  else if (ratio > 1.45 && ratio <= 1.9) score += 12;
  else if (ratio >= 0.6) score += 8;
  else score -= 8;

  // Reward directly addressing key terms from the user's question
  const promptTerms = extractKeyTerms(prompt);
  const answerTerms = extractKeyTerms(text);
  if (promptTerms.size > 0) {
    let covered = 0;
    for (const t of promptTerms) {
      if (answerTerms.has(t)) covered++;
    }
    score += Math.round((covered / promptTerms.size) * 10);
  }

  return Math.max(40, Math.min(99, score));
}

export function evaluateAndSelectBest(
  prompt: string,
  rawRuns: ProviderResponseRaw[]
): {
  winner: EvaluatedProviderRun;
  evaluatedRuns: EvaluatedProviderRun[];
  consensusScore: number;
  selectionReason: string;
} {
  const successful = rawRuns.filter((r) => r.ok && r.text.trim().length > 0);
  if (successful.length === 0) {
    throw new Error('Keines der KI-Modelle konnte eine gültige Antwort liefern.');
  }

  const termSets = new Map<string, Set<string>>();
  for (const run of successful) {
    termSets.set(run.providerId, extractKeyTerms(run.text));
  }

  const avgLength =
    successful.reduce((sum, r) => sum + r.text.trim().length, 0) / successful.length;

  const evaluated: EvaluatedProviderRun[] = rawRuns.map((run) => {
    if (!run.ok || !run.text.trim()) {
      return {
        ...run,
        totalScore: 0,
        agreementScore: 0,
        clarityScore: 0,
        completenessScore: 0,
        spellingPenalty: 0,
        isWinner: false,
        rationale: run.error || 'Keine Antwort erhalten.',
      };
    }

    // Measure factual/topical overlap with the other responding models using stemmed overlap
    let agreementScore = 88;
    if (successful.length > 1) {
      const ownTerms = termSets.get(run.providerId)!;
      const sims: number[] = [];
      for (const other of successful) {
        if (other.providerId === run.providerId) continue;
        sims.push(overlapCoefficient(ownTerms, termSets.get(other.providerId)!));
      }
      const avgSim = sims.reduce((a, b) => a + b, 0) / sims.length;
      agreementScore = Math.round(Math.max(68, Math.min(98, 66 + avgSim * 78)));
    }

    const clarityScore = scoreClarity(run.text);
    const completenessScore = scoreCompleteness(run.text, prompt, avgLength);
    const issueCount = estimateSpellingIssueCount(run.text);
    const spellingPenalty = Math.min(14, issueCount * 3.5);

    const totalScore = Math.round(
      Math.max(
        35,
        Math.min(
          99,
          agreementScore * 0.42 +
            clarityScore * 0.28 +
            completenessScore * 0.30 -
            spellingPenalty
        )
      )
    );

    let rationale = 'Ausgewogene Antwort.';
    if (agreementScore >= 86 && clarityScore >= 84) {
      rationale = 'Höchste Übereinstimmung mit den anderen Modellen und sehr klare Struktur.';
    } else if (completenessScore >= 88) {
      rationale = 'Besonders vollständige und detaillierte Beantwortung deiner Frage.';
    } else if (issueCount > 0) {
      rationale = `${issueCount} sprachliche Auffälligkeit(en) erkannt; im Vergleich etwas abgestuft.`;
    }

    return {
      ...run,
      totalScore,
      agreementScore,
      clarityScore,
      completenessScore,
      spellingPenalty,
      isWinner: false,
      rationale,
    };
  });

  // Sort successful runs to pick highest-scoring answer
  const sortedSuccess = evaluated
    .filter((r) => r.ok && r.text.trim().length > 0)
    .sort((a, b) => b.totalScore - a.totalScore || a.spellingPenalty - b.spellingPenalty || a.latencyMs - b.latencyMs);

  const winnerId = sortedSuccess[0].providerId;
  for (const run of evaluated) {
    run.isWinner = run.providerId === winnerId;
  }

  const winner = evaluated.find((r) => r.isWinner)!;
  const consensusScore = Math.round(
    sortedSuccess.reduce((sum, r) => sum + r.agreementScore, 0) / sortedSuccess.length
  );

  const selectionReason =
    successful.length === 1
      ? `${winner.providerName} lieferte die einzige verfügbare Antwort.`
      : `${winner.providerName} erzielte die höchste Gesamtzuverlässigkeit (${winner.totalScore}/100) bei ${consensusScore}% Übereinstimmung über ${successful.length} KI-Modelle.`;

  return { winner, evaluatedRuns: evaluated, consensusScore, selectionReason };
}
