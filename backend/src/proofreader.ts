import { config } from './config.js';
import type { CorrectionItem, ProofreadResult } from './types.js';

interface PatternRule {
  regex: RegExp;
  replacement: string | ((match: string, ...groups: string[]) => string);
  category: CorrectionItem['category'];
  reason: string;
}

const GERMAN_RULES: PatternRule[] = [
  // Common typos / spelling errors in German AI outputs
  { regex: /\bvielleicht\b/gi, replacement: (m) => preserveCase(m, 'vielleicht'), category: 'Rechtschreibung', reason: 'Standard-Schreibweise' },
  { regex: /\bvieleicht\b/gi, replacement: (m) => preserveCase(m, 'vielleicht'), category: 'Rechtschreibung', reason: '„vielleicht“ wird mit doppeltem „l“ geschrieben.' },
  { regex: /\bvilleicht\b/gi, replacement: (m) => preserveCase(m, 'vielleicht'), category: 'Rechtschreibung', reason: '„vielleicht“ wird mit „ie“ und „ll“ geschrieben.' },
  { regex: /\beigentlcih\b/gi, replacement: (m) => preserveCase(m, 'eigentlich'), category: 'Rechtschreibung', reason: 'Buchstabendreher in „eigentlich“ korrigiert.' },
  { regex: /\bnaturlich\b/gi, replacement: (m) => preserveCase(m, 'natürlich'), category: 'Rechtschreibung', reason: 'Umlaut „ü“ in „natürlich“ ergänzt.' },
  { regex: /\bnatürlich\b/gi, replacement: (m) => preserveCase(m, 'natürlich'), category: 'Rechtschreibung', reason: 'Standard' },
  { regex: /\bzumindestens\b/gi, replacement: (m) => preserveCase(m, 'zumindest'), category: 'Stil', reason: 'Standardsprachlich korrekt ist „zumindest“.' },
  { regex: /\bwarscheinlich\b/gi, replacement: (m) => preserveCase(m, 'wahrscheinlich'), category: 'Rechtschreibung', reason: 'Dehnungs-h in „wahrscheinlich“ ergänzt.' },
  { regex: /\bstandart\b/gi, replacement: (m) => preserveCase(m, 'Standard'), category: 'Rechtschreibung', reason: '„Standard“ endet auf „d“.' },
  { regex: /\bstandarts\b/gi, replacement: (m) => preserveCase(m, 'Standards'), category: 'Rechtschreibung', reason: '„Standards“ wird mit „d“ geschrieben.' },
  { regex: /\bseperat\b/gi, replacement: (m) => preserveCase(m, 'separat'), category: 'Rechtschreibung', reason: '„separat“ wird mit „a“ in der zweiten Silbe geschrieben.' },
  { regex: /\bgarantiertt\b/gi, replacement: (m) => preserveCase(m, 'garantiert'), category: 'Rechtschreibung', reason: 'Doppeltes „t“ am Wortende entfernt.' },
  { regex: /\brechtschreibfehleren\b/gi, replacement: (m) => preserveCase(m, 'Rechtschreibfehlern'), category: 'Rechtschreibung', reason: 'Korrekte Dativ-Plural-Form.' },
  { regex: /\banwort\b/gi, replacement: (m) => preserveCase(m, 'Antwort'), category: 'Rechtschreibung', reason: 'Fehlendes „t“ in „Antwort“ ergänzt.' },
  { regex: /\bantwortetn\b/gi, replacement: (m) => preserveCase(m, 'antworten'), category: 'Rechtschreibung', reason: 'Tippfehler in „antworten“ korrigiert.' },
  { regex: /\bnächts\b/gi, replacement: (m) => preserveCase(m, 'nichts'), category: 'Rechtschreibung', reason: 'Tippfehler korrigiert.' },
  { regex: /\bintressant\b/gi, replacement: (m) => preserveCase(m, 'interessant'), category: 'Rechtschreibung', reason: 'Fehlendes „e“ in „interessant“ ergänzt.' },
  { regex: /\bintressante\b/gi, replacement: (m) => preserveCase(m, 'interessante'), category: 'Rechtschreibung', reason: 'Fehlendes „e“ in „interessante“ ergänzt.' },
  { regex: /\bfuntioniert\b/gi, replacement: (m) => preserveCase(m, 'funktioniert'), category: 'Rechtschreibung', reason: 'Fehlendes „k“ in „funktioniert“ ergänzt.' },
  { regex: /\bempfelen\b/gi, replacement: (m) => preserveCase(m, 'empfehlen'), category: 'Rechtschreibung', reason: 'Dehnungs-h in „empfehlen“ ergänzt.' },
  { regex: /\bempfelung\b/gi, replacement: (m) => preserveCase(m, 'Empfehlung'), category: 'Rechtschreibung', reason: 'Dehnungs-h und Großschreibung in „Empfehlung“.' },
  { regex: /\bzuverlässsig\b/gi, replacement: (m) => preserveCase(m, 'zuverlässig'), category: 'Rechtschreibung', reason: 'Dreifaches „s“ korrigiert.' },
  { regex: /\bzuverläsig\b/gi, replacement: (m) => preserveCase(m, 'zuverlässig'), category: 'Rechtschreibung', reason: '„zuverlässig“ wird mit doppeltem „s“ geschrieben.' },
  { regex: /\bwiederspiegeln\b/gi, replacement: (m) => preserveCase(m, 'widerspiegeln'), category: 'Rechtschreibung', reason: '„widerspiegeln“ wird ohne „e“ geschrieben.' },
  { regex: /\bwiederspruch\b/gi, replacement: (m) => preserveCase(m, 'Widerspruch'), category: 'Rechtschreibung', reason: '„Widerspruch“ wird ohne „e“ geschrieben.' },
  { regex: /\bhäckchen\b/gi, replacement: (m) => preserveCase(m, 'Häkchen'), category: 'Rechtschreibung', reason: '„Häkchen“ wird ohne „c“ geschrieben.' },
  { regex: /\bmaschiene\b/gi, replacement: (m) => preserveCase(m, 'Maschine'), category: 'Rechtschreibung', reason: '„Maschine“ wird nur mit „i“ geschrieben.' },
  { regex: /\brezeppt\b/gi, replacement: (m) => preserveCase(m, 'Rezept'), category: 'Rechtschreibung', reason: 'Doppeltes „p“ entfernt.' },
  { regex: /\bnemlich\b/gi, replacement: (m) => preserveCase(m, 'nämlich'), category: 'Rechtschreibung', reason: '„nämlich“ wird mit „ä“ geschrieben.' },
  { regex: /\bdeswegen,\s+weil\b/gi, replacement: (m) => preserveCase(m, 'weil'), category: 'Stil', reason: 'Doppelung „deswegen, weil“ gestrafft.' },
  { regex: /\bseid\s+(dem|einem|einer|zwei|drei|jahren|kurzem|langem|heute|gestern)\b/gi, replacement: (_m, g1) => `seit ${g1}`, category: 'Grammatik', reason: 'Zeitangaben werden mit „seit“ (t) geschrieben, nicht „seid“.' },
  { regex: /\bauf\s+jedenfall\b/gi, replacement: (m) => preserveCase(m, 'auf jeden Fall'), category: 'Rechtschreibung', reason: '„auf jeden Fall“ wird getrennt und „Fall“ großgeschrieben.' },
  { regex: /\bgarnicht\b/gi, replacement: (m) => preserveCase(m, 'gar nicht'), category: 'Rechtschreibung', reason: '„gar nicht“ wird getrennt geschrieben.' },
  { regex: /\bgarkein\b/gi, replacement: (m) => preserveCase(m, 'gar kein'), category: 'Rechtschreibung', reason: '„gar kein“ wird getrennt geschrieben.' },
  { regex: /\bgarkeine\b/gi, replacement: (m) => preserveCase(m, 'gar keine'), category: 'Rechtschreibung', reason: '„gar keine“ wird getrennt geschrieben.' },
  { regex: /\bsobalt\b/gi, replacement: (m) => preserveCase(m, 'sobald'), category: 'Rechtschreibung', reason: '„sobald“ endet auf „d“.' },
  { regex: /\bim\s+voraus\b/g, replacement: 'im Voraus', category: 'Groß-/Kleinschreibung', reason: '„im Voraus“ wird großgeschrieben.' },
  { regex: /\bzugunsten\b/g, replacement: 'zugunsten', category: 'Rechtschreibung', reason: 'Standard' },
  { regex: /(?<![\p{L}])das\s+heisst(?![\p{L}])/giu, replacement: (m) => preserveCase(m, 'das heißt'), category: 'Rechtschreibung', reason: 'Nach Diphthong „ei“ folgt in Deutschland/Österreich „ß“.' },
  { regex: /(?<![\p{L}])heisst(?![\p{L}])/giu, replacement: (m) => preserveCase(m, 'heißt'), category: 'Rechtschreibung', reason: 'Nach „ei“ steht „ß“ („heißt“).' },
  { regex: /(?<![\p{L}])weiss(?![\p{L}])/giu, replacement: (m) => preserveCase(m, 'weiß'), category: 'Rechtschreibung', reason: 'Nach „ei“ steht „ß“ („weiß“).' },
  { regex: /(?<![\p{L}])muß(?![\p{L}])/giu, replacement: (m) => preserveCase(m, 'muss'), category: 'Rechtschreibung', reason: 'Nach kurzem Vokal steht „ss“ („muss“).' },
  { regex: /(?<![\p{L}])daß(?![\p{L}])/giu, replacement: (m) => preserveCase(m, 'dass'), category: 'Rechtschreibung', reason: 'Nach kurzem Vokal steht „ss“ („dass“).' },
  { regex: /(?<![\p{L}])größer\s+wie(?![\p{L}])/giu, replacement: (m) => preserveCase(m, 'größer als'), category: 'Grammatik', reason: 'Nach dem Komparativ folgt „als“, nicht „wie“.' },
  { regex: /(?<![\p{L}])besser\s+wie(?![\p{L}])/giu, replacement: (m) => preserveCase(m, 'besser als'), category: 'Grammatik', reason: 'Nach dem Komparativ folgt „als“, nicht „wie“.' },
  { regex: /(?<![\p{L}])schneller\s+wie(?![\p{L}])/giu, replacement: (m) => preserveCase(m, 'schneller als'), category: 'Grammatik', reason: 'Nach dem Komparativ folgt „als“, nicht „wie“.' },
  { regex: /(?<![\p{L}])einzige\s+richtige(?![\p{L}])/giu, replacement: 'einzig Richtige', category: 'Groß-/Kleinschreibung', reason: 'Substantiviertes Adjektiv großgeschrieben.' },
  // Common accidental double words
  { regex: /(?<![\p{L}])(der|die|das|ein|eine|und|oder|ist|sind|im|in|zu|von|mit|für|auf)\s+\1(?![\p{L}])/giu, replacement: '$1', category: 'Rechtschreibung', reason: 'Versehentliche Wortwiederholung entfernt.' },
  // Punctuation spacing errors (skip markdown characters like **, `, _)
  { regex: /\s+([,.!?;:])/g, replacement: '$1', category: 'Zeichensetzung', reason: 'Leerzeichen vor dem Satzzeichen entfernt.' },
  { regex: /([,.!?;:])([^\s\d"'»)\]\n.,!?;:*_`#])/g, replacement: '$1 $2', category: 'Zeichensetzung', reason: 'Fehlendes Leerzeichen nach dem Satzzeichen ergänzt.' },
  // Multiple spaces inside a line
  { regex: /([A-Za-zÄÖÜäöüß0-9.,!?;:])[ ]{2,}([A-Za-zÄÖÜäöüß0-9])/g, replacement: '$1 $2', category: 'Zeichensetzung', reason: 'Doppeltes Leerzeichen bereinigt.' },
];

function preserveCase(source: string, target: string): string {
  if (!source || !target) return target;
  if (source === source.toUpperCase() && source.length > 1) return target.toUpperCase();
  if (source[0] === source[0].toUpperCase() && source[0] !== source[0].toLowerCase()) {
    return target[0].toUpperCase() + target.slice(1);
  }
  return target;
}

export function runInternalProofread(text: string): {
  correctedText: string;
  corrections: CorrectionItem[];
} {
  let working = text;
  const corrections: CorrectionItem[] = [];
  const seenKeys = new Set<string>();

  for (const rule of GERMAN_RULES) {
    // Skip no-op identity rules
    if (typeof rule.replacement === 'string' && rule.reason === 'Standard') continue;

    working = working.replace(rule.regex, (fullMatch, ...args) => {
      const replacement =
        typeof rule.replacement === 'function'
          ? rule.replacement(fullMatch, ...args)
          : fullMatch.replace(rule.regex, rule.replacement);

      if (replacement !== fullMatch) {
        const key = `${rule.category}:${fullMatch}->${replacement}`;
        if (!seenKeys.has(key) && corrections.length < 30) {
          seenKeys.add(key);
          const isSpaceBeforePunct = rule.reason.includes('vor dem Satzzeichen');
          const isSpaceAfterPunct = rule.reason.includes('nach dem Satzzeichen');
          const isDoubleSpace = rule.reason.includes('Doppeltes Leerzeichen');
          corrections.push({
            original: isSpaceBeforePunct
              ? `␣${fullMatch.trim()}`
              : isDoubleSpace
              ? fullMatch.replace(/ {2,}/g, '␣␣')
              : fullMatch.trim() || fullMatch,
            corrected: isSpaceAfterPunct
              ? replacement.replace(' ', '␣')
              : isDoubleSpace
              ? replacement.replace(' ', '␣')
              : replacement.trim() || replacement,
            category: rule.category,
            reason: rule.reason,
          });
        }
      }
      return replacement;
    });
  }

  // Ensure sentences after . ! ? start with uppercase (skipping markdown code blocks and URLs)
  const lines = working.split('\n');
  let inCodeBlock = false;
  for (let i = 0; i < lines.length; i++) {
    const trimmed = lines[i].trim();
    if (trimmed.startsWith('```')) {
      inCodeBlock = !inCodeBlock;
      continue;
    }
    if (inCodeBlock) continue;

    lines[i] = lines[i].replace(/(^|[.!?]\s+)([a-zäöü])/g, (match, prefix: string, ch: string) => {
      // Avoid capitalizing abbreviations or URLs
      if (prefix.includes('http') || prefix.trim() === 'z.' || prefix.trim() === 'B.') return match;
      const upper = ch.toUpperCase();
      const origSample = ch;
      const key = `cap:${prefix.trim()}:${origSample}->${upper}`;
      if (!seenKeys.has(key) && corrections.length < 30 && prefix.length > 0) {
        seenKeys.add(key);
        corrections.push({
          original: `${prefix.trim()} ${origSample}`.trim(),
          corrected: `${prefix.trim()} ${upper}`.trim(),
          category: 'Groß-/Kleinschreibung',
          reason: 'Satzanfänge werden großgeschrieben.',
        });
      }
      return `${prefix}${upper}`;
    });
  }

  working = lines.join('\n').trim();

  // Remove accidental leading/trailing multiple blank lines
  working = working.replace(/\n{3,}/g, '\n\n');

  return { correctedText: working, corrections };
}

interface LanguageToolMatch {
  message: string;
  offset: number;
  length: number;
  replacements: Array<{ value: string }>;
  rule?: { category?: { id?: string; name?: string } };
}

async function applyLanguageToolIfConfigured(
  text: string
): Promise<{ text: string; corrections: CorrectionItem[]; used: boolean }> {
  if (!config.languagetool.url) {
    return { text, corrections: [], used: false };
  }

  try {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), 3200);
    const params = new URLSearchParams({
      text,
      language: 'de-DE',
      enabledOnly: 'false',
    });

    const resp = await fetch(config.languagetool.url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: params,
      signal: controller.signal,
    });
    clearTimeout(timer);

    if (!resp.ok) return { text, corrections: [], used: false };

    const data = (await resp.json()) as { matches?: LanguageToolMatch[] };
    const matches = (data.matches ?? []).filter(
      (m) => m.replacements && m.replacements.length > 0 && m.length > 0
    );

    if (matches.length === 0) return { text, corrections: [], used: true };

    // Apply from end to start so offsets remain valid
    const sorted = [...matches].sort((a, b) => b.offset - a.offset);
    let updated = text;
    const corrections: CorrectionItem[] = [];

    for (const match of sorted) {
      const original = updated.slice(match.offset, match.offset + match.length);
      const suggestion = match.replacements[0].value;
      if (!suggestion || suggestion === original) continue;
      // Skip replacements inside markdown symbols
      if (original.includes('`') || original.includes('*') || original.includes('http')) continue;

      updated = updated.slice(0, match.offset) + suggestion + updated.slice(match.offset + match.length);
      const catId = match.rule?.category?.id ?? '';
      let category: CorrectionItem['category'] = 'Grammatik';
      if (catId.includes('TYPOS')) category = 'Rechtschreibung';
      else if (catId.includes('PUNCT')) category = 'Zeichensetzung';
      else if (catId.includes('CASING')) category = 'Groß-/Kleinschreibung';
      else if (catId.includes('STYLE')) category = 'Stil';

      corrections.unshift({
        original,
        corrected: suggestion,
        category,
        reason: match.message,
      });
    }

    return { text: updated, corrections: corrections.slice(0, 25), used: true };
  } catch {
    return { text, corrections: [], used: false };
  }
}

export async function proofreadAnswer(
  text: string,
  enabled: boolean
): Promise<ProofreadResult> {
  if (!enabled) {
    return {
      checked: false,
      originalText: text,
      correctedText: text,
      corrections: [],
      errorCount: 0,
      engine: 'skipped',
      summary: 'Automatische Rechtschreibprüfung in den Einstellungen deaktiviert.',
    };
  }

  const internal = runInternalProofread(text);
  const lt = await applyLanguageToolIfConfigured(internal.correctedText);

  const allCorrections = [...internal.corrections, ...lt.corrections];
  const uniqueCorrections: CorrectionItem[] = [];
  const dedup = new Set<string>();
  for (const item of allCorrections) {
    const key = `${item.original.toLowerCase()}->${item.corrected.toLowerCase()}`;
    if (!dedup.has(key)) {
      dedup.add(key);
      uniqueCorrections.push(item);
    }
  }

  const count = uniqueCorrections.length;
  const summary =
    count === 0
      ? 'Geprüft: Keine Rechtschreib-, Grammatik- oder Zeichensetzungsfehler gefunden.'
      : count === 1
      ? 'Geprüft & 1 Fehler automatisch korrigiert.'
      : `Geprüft & ${count} Fehler automatisch korrigiert.`;

  return {
    checked: true,
    originalText: text,
    correctedText: lt.text,
    corrections: uniqueCorrections,
    errorCount: count,
    engine: lt.used ? 'languagetool+internal-de' : 'internal-de',
    summary,
  };
}

export function estimateSpellingIssueCount(text: string): number {
  return runInternalProofread(text).corrections.length;
}
