import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { DatabaseSync } from 'node:sqlite';
import { ALL_PROVIDER_IDS, config, type ProviderId } from './config.js';
import type {
  AuthProviderType,
  ConversationRecord,
  EvaluatedProviderRun,
  MessageRecord,
  ProofreadResult,
  UserRecord,
} from './types.js';

const dbDir = path.dirname(config.databasePath);
fs.mkdirSync(dbDir, { recursive: true });

export const db = new DatabaseSync(config.databasePath);

db.exec(`
  PRAGMA journal_mode = WAL;
  PRAGMA foreign_keys = ON;

  CREATE TABLE IF NOT EXISTS users (
    id TEXT PRIMARY KEY,
    display_name TEXT NOT NULL,
    email TEXT UNIQUE,
    phone TEXT UNIQUE,
    password_hash TEXT,
    auth_provider TEXT NOT NULL,
    external_subject TEXT,
    avatar_url TEXT,
    preferred_providers TEXT NOT NULL,
    auto_proofread INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
  );

  CREATE UNIQUE INDEX IF NOT EXISTS idx_users_provider_subject
    ON users(auth_provider, external_subject)
    WHERE external_subject IS NOT NULL;

  CREATE TABLE IF NOT EXISTS sessions (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    token_hash TEXT NOT NULL UNIQUE,
    device_label TEXT,
    expires_at TEXT NOT NULL,
    created_at TEXT NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
  );

  CREATE TABLE IF NOT EXISTS phone_otps (
    id TEXT PRIMARY KEY,
    phone TEXT NOT NULL,
    code_hash TEXT NOT NULL,
    attempts INTEGER NOT NULL DEFAULT 0,
    expires_at TEXT NOT NULL,
    consumed_at TEXT,
    created_at TEXT NOT NULL
  );

  CREATE INDEX IF NOT EXISTS idx_phone_otps_phone ON phone_otps(phone, created_at);

  CREATE TABLE IF NOT EXISTS conversations (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    title TEXT NOT NULL,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
  );

  CREATE INDEX IF NOT EXISTS idx_conversations_user ON conversations(user_id, updated_at DESC);

  CREATE TABLE IF NOT EXISTS messages (
    id TEXT PRIMARY KEY,
    conversation_id TEXT NOT NULL,
    role TEXT NOT NULL,
    content TEXT NOT NULL,
    raw_winner_content TEXT,
    winner_provider_id TEXT,
    winner_provider_name TEXT,
    consensus_score REAL,
    selection_reason TEXT,
    proofread_json TEXT,
    provider_runs_json TEXT,
    created_at TEXT NOT NULL,
    FOREIGN KEY (conversation_id) REFERENCES conversations(id) ON DELETE CASCADE
  );

  CREATE INDEX IF NOT EXISTS idx_messages_conversation ON messages(conversation_id, created_at ASC);
`);

export function mapUserRow(row: Record<string, unknown>): UserRecord {
  let preferred: ProviderId[] = [...ALL_PROVIDER_IDS];
  try {
    const parsed = JSON.parse(String(row.preferred_providers ?? '[]'));
    if (Array.isArray(parsed) && parsed.length > 0) {
      preferred = parsed.filter((item): item is ProviderId =>
        ALL_PROVIDER_IDS.includes(item as ProviderId)
      );
    }
  } catch {
    preferred = [...ALL_PROVIDER_IDS];
  }
  if (preferred.length === 0) preferred = [...ALL_PROVIDER_IDS];

  return {
    id: String(row.id),
    displayName: String(row.display_name),
    email: row.email ? String(row.email) : null,
    phone: row.phone ? String(row.phone) : null,
    authProvider: String(row.auth_provider) as AuthProviderType,
    avatarUrl: row.avatar_url ? String(row.avatar_url) : null,
    preferredProviders: preferred,
    autoProofread: Boolean(Number(row.auto_proofread ?? 1)),
    createdAt: String(row.created_at),
    updatedAt: String(row.updated_at),
  };
}

export function mapMessageRow(row: Record<string, unknown>): MessageRecord {
  let proofread: ProofreadResult | null = null;
  let providerRuns: EvaluatedProviderRun[] | null = null;

  if (row.proofread_json) {
    try {
      proofread = JSON.parse(String(row.proofread_json)) as ProofreadResult;
    } catch {
      proofread = null;
    }
  }
  if (row.provider_runs_json) {
    try {
      providerRuns = JSON.parse(String(row.provider_runs_json)) as EvaluatedProviderRun[];
    } catch {
      providerRuns = null;
    }
  }

  return {
    id: String(row.id),
    conversationId: String(row.conversation_id),
    role: String(row.role) as 'user' | 'assistant',
    content: String(row.content),
    rawWinnerContent: row.raw_winner_content ? String(row.raw_winner_content) : null,
    winnerProviderId: row.winner_provider_id
      ? (String(row.winner_provider_id) as ProviderId)
      : null,
    winnerProviderName: row.winner_provider_name ? String(row.winner_provider_name) : null,
    consensusScore:
      row.consensus_score !== null && row.consensus_score !== undefined
        ? Number(row.consensus_score)
        : null,
    selectionReason: row.selection_reason ? String(row.selection_reason) : null,
    proofread,
    providerRuns,
    createdAt: String(row.created_at),
  };
}

export function getUserById(id: string): UserRecord | null {
  const row = db.prepare('SELECT * FROM users WHERE id = ?').get(id) as
    | Record<string, unknown>
    | undefined;
  return row ? mapUserRow(row) : null;
}

export function listConversations(userId: string): ConversationRecord[] {
  const rows = db
    .prepare(
      `
      SELECT
        c.id, c.user_id, c.title, c.created_at, c.updated_at,
        (SELECT COUNT(*) FROM messages m WHERE m.conversation_id = c.id) AS message_count,
        (SELECT m.content FROM messages m WHERE m.conversation_id = c.id ORDER BY m.created_at DESC LIMIT 1) AS last_message
      FROM conversations c
      WHERE c.user_id = ?
      ORDER BY c.updated_at DESC
    `
    )
    .all(userId) as Record<string, unknown>[];

  return rows.map((row) => ({
    id: String(row.id),
    userId: String(row.user_id),
    title: String(row.title),
    createdAt: String(row.created_at),
    updatedAt: String(row.updated_at),
    messageCount: Number(row.message_count ?? 0),
    lastMessagePreview: row.last_message
      ? String(row.last_message).replace(/\s+/g, ' ').slice(0, 90)
      : '',
  }));
}

export function getConversationForUser(
  conversationId: string,
  userId: string
): ConversationRecord | null {
  const row = db
    .prepare('SELECT * FROM conversations WHERE id = ? AND user_id = ?')
    .get(conversationId, userId) as Record<string, unknown> | undefined;

  if (!row) return null;
  return {
    id: String(row.id),
    userId: String(row.user_id),
    title: String(row.title),
    createdAt: String(row.created_at),
    updatedAt: String(row.updated_at),
  };
}

export function createConversation(userId: string, title: string): ConversationRecord {
  const id = crypto.randomUUID();
  const now = new Date().toISOString();
  const cleanTitle = title.trim().slice(0, 80) || 'Neuer Chat';
  db.prepare(
    'INSERT INTO conversations (id, user_id, title, created_at, updated_at) VALUES (?, ?, ?, ?, ?)'
  ).run(id, userId, cleanTitle, now, now);

  return {
    id,
    userId,
    title: cleanTitle,
    createdAt: now,
    updatedAt: now,
    messageCount: 0,
    lastMessagePreview: '',
  };
}

export function listMessages(conversationId: string): MessageRecord[] {
  const rows = db
    .prepare('SELECT * FROM messages WHERE conversation_id = ? ORDER BY created_at ASC')
    .all(conversationId) as Record<string, unknown>[];
  return rows.map(mapMessageRow);
}

export function insertUserMessage(conversationId: string, content: string): MessageRecord {
  const id = crypto.randomUUID();
  const now = new Date().toISOString();
  db.prepare(
    `INSERT INTO messages (id, conversation_id, role, content, created_at)
     VALUES (?, ?, 'user', ?, ?)`
  ).run(id, conversationId, content, now);
  db.prepare('UPDATE conversations SET updated_at = ? WHERE id = ?').run(now, conversationId);

  return {
    id,
    conversationId,
    role: 'user',
    content,
    createdAt: now,
  };
}

export function insertAssistantMessage(params: {
  conversationId: string;
  content: string;
  rawWinnerContent: string;
  winnerProviderId: ProviderId;
  winnerProviderName: string;
  consensusScore: number;
  selectionReason: string;
  proofread: ProofreadResult;
  providerRuns: EvaluatedProviderRun[];
}): MessageRecord {
  const id = crypto.randomUUID();
  const now = new Date().toISOString();
  db.prepare(
    `INSERT INTO messages (
      id, conversation_id, role, content, raw_winner_content,
      winner_provider_id, winner_provider_name, consensus_score,
      selection_reason, proofread_json, provider_runs_json, created_at
    ) VALUES (?, ?, 'assistant', ?, ?, ?, ?, ?, ?, ?, ?, ?)`
  ).run(
    id,
    params.conversationId,
    params.content,
    params.rawWinnerContent,
    params.winnerProviderId,
    params.winnerProviderName,
    params.consensusScore,
    params.selectionReason,
    JSON.stringify(params.proofread),
    JSON.stringify(params.providerRuns),
    now
  );
  db.prepare('UPDATE conversations SET updated_at = ? WHERE id = ?').run(
    now,
    params.conversationId
  );

  return {
    id,
    conversationId: params.conversationId,
    role: 'assistant',
    content: params.content,
    rawWinnerContent: params.rawWinnerContent,
    winnerProviderId: params.winnerProviderId,
    winnerProviderName: params.winnerProviderName,
    consensusScore: params.consensusScore,
    selectionReason: params.selectionReason,
    proofread: params.proofread,
    providerRuns: params.providerRuns,
    createdAt: now,
  };
}

export function deleteConversation(conversationId: string, userId: string): boolean {
  const result = db
    .prepare('DELETE FROM conversations WHERE id = ? AND user_id = ?')
    .run(conversationId, userId);
  return Number(result.changes) > 0;
}

export function renameConversation(conversationId: string, userId: string, title: string): boolean {
  const cleanTitle = title.trim().slice(0, 80) || 'Chat';
  const result = db
    .prepare('UPDATE conversations SET title = ?, updated_at = ? WHERE id = ? AND user_id = ?')
    .run(cleanTitle, new Date().toISOString(), conversationId, userId);
  return Number(result.changes) > 0;
}

export function updateUserPreferences(
  userId: string,
  updates: {
    displayName?: string;
    preferredProviders?: ProviderId[];
    autoProofread?: boolean;
  }
): UserRecord | null {
  const current = getUserById(userId);
  if (!current) return null;

  const displayName = updates.displayName?.trim() || current.displayName;
  const preferredProviders =
    updates.preferredProviders && updates.preferredProviders.length > 0
      ? updates.preferredProviders
      : current.preferredProviders;
  const autoProofread =
    updates.autoProofread !== undefined ? updates.autoProofread : current.autoProofread;

  db.prepare(
    `UPDATE users
     SET display_name = ?, preferred_providers = ?, auto_proofread = ?, updated_at = ?
     WHERE id = ?`
  ).run(
    displayName,
    JSON.stringify(preferredProviders),
    autoProofread ? 1 : 0,
    new Date().toISOString(),
    userId
  );

  return getUserById(userId);
}
