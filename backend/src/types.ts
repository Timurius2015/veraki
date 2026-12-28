import type { ProviderId } from './config.js';

export type AuthProviderType = 'email' | 'phone' | 'google' | 'facebook';

export interface UserRecord {
  id: string;
  displayName: string;
  email: string | null;
  phone: string | null;
  authProvider: AuthProviderType;
  avatarUrl: string | null;
  preferredProviders: ProviderId[];
  autoProofread: boolean;
  createdAt: string;
  updatedAt: string;
}

export interface ConversationRecord {
  id: string;
  userId: string;
  title: string;
  createdAt: string;
  updatedAt: string;
  messageCount?: number;
  lastMessagePreview?: string;
}

export interface CorrectionItem {
  original: string;
  corrected: string;
  category: 'Rechtschreibung' | 'Grammatik' | 'Zeichensetzung' | 'Stil' | 'Groß-/Kleinschreibung';
  reason: string;
}

export interface ProofreadResult {
  checked: boolean;
  originalText: string;
  correctedText: string;
  corrections: CorrectionItem[];
  errorCount: number;
  engine: 'internal-de' | 'languagetool+internal-de' | 'skipped';
  summary: string;
}

export interface ProviderResponseRaw {
  providerId: ProviderId;
  providerName: string;
  model: string;
  text: string;
  latencyMs: number;
  mode: 'live' | 'demo';
  ok: boolean;
  error?: string;
}

export interface EvaluatedProviderRun extends ProviderResponseRaw {
  totalScore: number;
  agreementScore: number;
  clarityScore: number;
  completenessScore: number;
  spellingPenalty: number;
  isWinner: boolean;
  rationale: string;
}

export interface MessageRecord {
  id: string;
  conversationId: string;
  role: 'user' | 'assistant';
  content: string;
  rawWinnerContent?: string | null;
  winnerProviderId?: ProviderId | null;
  winnerProviderName?: string | null;
  consensusScore?: number | null;
  selectionReason?: string | null;
  proofread?: ProofreadResult | null;
  providerRuns?: EvaluatedProviderRun[] | null;
  createdAt: string;
}

export interface ChatTurnHistoryItem {
  role: 'user' | 'assistant';
  content: string;
}
