import crypto from 'node:crypto';
import type { NextFunction, Request, Response } from 'express';
import { ALL_PROVIDER_IDS, config } from './config.js';
import { db, getUserById, mapUserRow } from './db.js';
import type { AuthProviderType, UserRecord } from './types.js';

export interface AuthenticatedRequest extends Request {
  user?: UserRecord;
  sessionId?: string;
}

const SESSION_TTL_DAYS = 30;
const OTP_TTL_MINUTES = 10;

function sha256(value: string): string {
  return crypto.createHash('sha256').update(value).digest('hex');
}

export function hashPassword(password: string): string {
  const salt = crypto.randomBytes(16).toString('hex');
  const derived = crypto.scryptSync(password, salt, 64).toString('hex');
  return `${salt}:${derived}`;
}

export function verifyPassword(password: string, storedHash: string): boolean {
  const [salt, keyHex] = storedHash.split(':');
  if (!salt || !keyHex) return false;
  const derived = crypto.scryptSync(password, salt, 64);
  const stored = Buffer.from(keyHex, 'hex');
  if (derived.length !== stored.length) return false;
  return crypto.timingSafeEqual(derived, stored);
}

export function normalizeEmail(raw: string): string {
  return raw.trim().toLowerCase();
}

export function normalizePhone(raw: string): string {
  const stripped = raw.trim().replace(/[^\d+]/g, '');
  if (stripped.startsWith('00')) return `+${stripped.slice(2)}`;
  if (stripped.startsWith('+')) return stripped;
  if (stripped.startsWith('0')) return `+49${stripped.slice(1)}`;
  return `+${stripped}`;
}

export function issueSession(userId: string, deviceLabel?: string): { token: string; expiresAt: string } {
  const sessionId = crypto.randomUUID();
  const rawToken = `vk_${crypto.randomBytes(32).toString('base64url')}`;
  const tokenHash = sha256(rawToken);
  const now = new Date();
  const expiresAt = new Date(now.getTime() + SESSION_TTL_DAYS * 24 * 60 * 60 * 1000).toISOString();

  db.prepare(
    `INSERT INTO sessions (id, user_id, token_hash, device_label, expires_at, created_at)
     VALUES (?, ?, ?, ?, ?, ?)`
  ).run(sessionId, userId, tokenHash, (deviceLabel ?? 'unbekannt').slice(0, 100), expiresAt, now.toISOString());

  return { token: rawToken, expiresAt };
}

export function revokeSessionByToken(token: string): void {
  db.prepare('DELETE FROM sessions WHERE token_hash = ?').run(sha256(token));
}

export function extractBearerToken(req: Request): string | null {
  const header = req.headers.authorization;
  if (!header) return null;
  const [scheme, token] = header.split(' ');
  if (scheme?.toLowerCase() !== 'bearer' || !token) return null;
  return token.trim();
}

export function requireAuth(req: AuthenticatedRequest, res: Response, next: NextFunction): void {
  const token = extractBearerToken(req);
  if (!token) {
    res.status(401).json({
      error: 'Anmeldung erforderlich. Bitte melde dich an oder registriere dich zuerst.',
      code: 'AUTH_REQUIRED',
    });
    return;
  }

  const row = db
    .prepare(
      `SELECT s.id AS session_id, s.expires_at, u.*
       FROM sessions s
       JOIN users u ON u.id = s.user_id
       WHERE s.token_hash = ?`
    )
    .get(sha256(token)) as Record<string, unknown> | undefined;

  if (!row) {
    res.status(401).json({
      error: 'Sitzung ungültig oder abgelaufen. Bitte melde dich erneut an.',
      code: 'SESSION_INVALID',
    });
    return;
  }

  if (new Date(String(row.expires_at)).getTime() < Date.now()) {
    db.prepare('DELETE FROM sessions WHERE id = ?').run(String(row.session_id));
    res.status(401).json({
      error: 'Deine Sitzung ist abgelaufen. Bitte melde dich erneut an.',
      code: 'SESSION_EXPIRED',
    });
    return;
  }

  req.sessionId = String(row.session_id);
  req.user = mapUserRow(row);
  next();
}

export function registerWithEmail(params: {
  displayName: string;
  email: string;
  password: string;
  deviceLabel?: string;
}): { user: UserRecord; token: string; expiresAt: string } {
  const email = normalizeEmail(params.email);
  const existing = db.prepare('SELECT id FROM users WHERE email = ?').get(email);
  if (existing) {
    throw new AuthError('Diese E-Mail-Adresse ist bereits registriert. Bitte melde dich an.', 409);
  }

  const id = crypto.randomUUID();
  const now = new Date().toISOString();
  const passwordHash = hashPassword(params.password);
  const displayName = params.displayName.trim() || email.split('@')[0];

  db.prepare(
    `INSERT INTO users (
      id, display_name, email, phone, password_hash, auth_provider,
      preferred_providers, auto_proofread, created_at, updated_at
    ) VALUES (?, ?, ?, NULL, ?, 'email', ?, 1, ?, ?)`
  ).run(id, displayName, email, passwordHash, JSON.stringify(ALL_PROVIDER_IDS), now, now);

  const user = getUserById(id)!;
  const session = issueSession(id, params.deviceLabel);
  return { user, ...session };
}

export function loginWithEmail(params: {
  email: string;
  password: string;
  deviceLabel?: string;
}): { user: UserRecord; token: string; expiresAt: string } {
  const email = normalizeEmail(params.email);
  const row = db.prepare('SELECT * FROM users WHERE email = ?').get(email) as
    | Record<string, unknown>
    | undefined;

  if (!row) {
    throw new AuthError('E-Mail oder Passwort ist falsch.', 401);
  }

  const storedHash = row.password_hash ? String(row.password_hash) : '';
  if (!storedHash) {
    throw new AuthError(
      `Dieses Konto wurde mit ${String(row.auth_provider)} erstellt. Bitte nutze diese Anmeldemethode.`,
      400
    );
  }

  if (!verifyPassword(params.password, storedHash)) {
    throw new AuthError('E-Mail oder Passwort ist falsch.', 401);
  }

  const user = mapUserRow(row);
  const session = issueSession(user.id, params.deviceLabel);
  return { user, ...session };
}

export async function requestPhoneOtp(rawPhone: string): Promise<{
  phone: string;
  expiresInSeconds: number;
  deliveryMode: 'live' | 'demo';
  demoCode?: string;
}> {
  const phone = normalizePhone(rawPhone);
  if (!/^\+\d{8,15}$/.test(phone)) {
    throw new AuthError('Bitte gib eine gültige Telefonnummer ein (z. B. +49 170 1234567).', 400);
  }

  const oneMinuteAgo = new Date(Date.now() - 30 * 1000).toISOString();
  const recent = db
    .prepare('SELECT COUNT(*) AS cnt FROM phone_otps WHERE phone = ? AND created_at > ?')
    .get(phone, oneMinuteAgo) as { cnt: number };
  if (recent.cnt >= 3) {
    throw new AuthError('Bitte warte kurz, bevor du einen neuen SMS-Code anforderst.', 429);
  }

  const code = String(crypto.randomInt(100000, 999999));
  const codeHash = sha256(`${phone}:${code}:${config.jwtSecret}`);
  const id = crypto.randomUUID();
  const now = new Date();
  const expiresAt = new Date(now.getTime() + OTP_TTL_MINUTES * 60 * 1000).toISOString();

  db.prepare(
    `INSERT INTO phone_otps (id, phone, code_hash, attempts, expires_at, created_at)
     VALUES (?, ?, ?, 0, ?, ?)`
  ).run(id, phone, codeHash, expiresAt, now.toISOString());

  if (config.sms.twilioSid && config.sms.twilioToken && config.sms.twilioFrom) {
    const body = new URLSearchParams({
      From: config.sms.twilioFrom,
      To: phone,
      Body: `Dein VeraKI Bestätigungscode lautet: ${code} (10 Minuten gültig).`,
    });
    const authHeader = Buffer.from(`${config.sms.twilioSid}:${config.sms.twilioToken}`).toString(
      'base64'
    );
    const resp = await fetch(
      `https://api.twilio.com/2010-04-01/Accounts/${config.sms.twilioSid}/Messages.json`,
      {
        method: 'POST',
        headers: {
          Authorization: `Basic ${authHeader}`,
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body,
      }
    );
    if (!resp.ok) {
      throw new AuthError('SMS-Versand fehlgeschlagen. Bitte überprüfe die Twilio-Konfiguration.', 502);
    }
    return {
      phone,
      expiresInSeconds: OTP_TTL_MINUTES * 60,
      deliveryMode: 'live',
    };
  }

  return {
    phone,
    expiresInSeconds: OTP_TTL_MINUTES * 60,
    deliveryMode: 'demo',
    demoCode: code,
  };
}

export function verifyPhoneOtp(params: {
  phone: string;
  code: string;
  displayName?: string;
  deviceLabel?: string;
}): { user: UserRecord; token: string; expiresAt: string; isNewUser: boolean } {
  const phone = normalizePhone(params.phone);
  const code = params.code.trim();

  const otpRow = db
    .prepare(
      `SELECT * FROM phone_otps
       WHERE phone = ? AND consumed_at IS NULL
       ORDER BY created_at DESC LIMIT 1`
    )
    .get(phone) as Record<string, unknown> | undefined;

  if (!otpRow) {
    throw new AuthError('Kein aktiver Code gefunden. Bitte fordere zuerst einen SMS-Code an.', 400);
  }

  if (new Date(String(otpRow.expires_at)).getTime() < Date.now()) {
    throw new AuthError('Der SMS-Code ist abgelaufen. Bitte fordere einen neuen an.', 400);
  }

  const attempts = Number(otpRow.attempts ?? 0);
  if (attempts >= 5) {
    throw new AuthError('Zu viele Fehlversuche. Bitte fordere einen neuen SMS-Code an.', 429);
  }

  const expectedHash = sha256(`${phone}:${code}:${config.jwtSecret}`);
  if (expectedHash !== String(otpRow.code_hash)) {
    db.prepare('UPDATE phone_otps SET attempts = attempts + 1 WHERE id = ?').run(String(otpRow.id));
    throw new AuthError('Der eingegebene SMS-Code ist nicht korrekt.', 401);
  }

  db.prepare('UPDATE phone_otps SET consumed_at = ? WHERE id = ?').run(
    new Date().toISOString(),
    String(otpRow.id)
  );

  let userRow = db.prepare('SELECT * FROM users WHERE phone = ?').get(phone) as
    | Record<string, unknown>
    | undefined;
  let isNewUser = false;

  if (!userRow) {
    isNewUser = true;
    const id = crypto.randomUUID();
    const now = new Date().toISOString();
    const fallbackName = params.displayName?.trim() || `Nutzer ${phone.slice(-4)}`;
    db.prepare(
      `INSERT INTO users (
        id, display_name, email, phone, password_hash, auth_provider,
        external_subject, preferred_providers, auto_proofread, created_at, updated_at
      ) VALUES (?, ?, NULL, ?, NULL, 'phone', ?, ?, 1, ?, ?)`
    ).run(id, fallbackName, phone, phone, JSON.stringify(ALL_PROVIDER_IDS), now, now);
    userRow = db.prepare('SELECT * FROM users WHERE id = ?').get(id) as Record<string, unknown>;
  }

  const user = mapUserRow(userRow);
  const session = issueSession(user.id, params.deviceLabel);
  return { user, ...session, isNewUser };
}

function upsertOAuthUser(params: {
  provider: 'google' | 'facebook';
  subject: string;
  email: string | null;
  displayName: string;
  avatarUrl?: string | null;
  deviceLabel?: string;
}): { user: UserRecord; token: string; expiresAt: string; isNewUser: boolean } {
  const email = params.email ? normalizeEmail(params.email) : null;

  let existing = db
    .prepare('SELECT * FROM users WHERE auth_provider = ? AND external_subject = ?')
    .get(params.provider, params.subject) as Record<string, unknown> | undefined;

  if (!existing && email) {
    existing = db.prepare('SELECT * FROM users WHERE email = ?').get(email) as
      | Record<string, unknown>
      | undefined;
  }

  let isNewUser = false;
  let userId: string;

  if (existing) {
    userId = String(existing.id);
    db.prepare(
      `UPDATE users SET updated_at = ?, avatar_url = COALESCE(?, avatar_url) WHERE id = ?`
    ).run(new Date().toISOString(), params.avatarUrl ?? null, userId);
  } else {
    isNewUser = true;
    userId = crypto.randomUUID();
    const now = new Date().toISOString();
    db.prepare(
      `INSERT INTO users (
        id, display_name, email, phone, password_hash, auth_provider,
        external_subject, avatar_url, preferred_providers, auto_proofread, created_at, updated_at
      ) VALUES (?, ?, ?, NULL, NULL, ?, ?, ?, ?, 1, ?, ?)`
    ).run(
      userId,
      params.displayName.trim() || `${params.provider === 'google' ? 'Google' : 'Facebook'}-Nutzer`,
      email,
      params.provider,
      params.subject,
      params.avatarUrl ?? null,
      JSON.stringify(ALL_PROVIDER_IDS),
      now,
      now
    );
  }

  const user = getUserById(userId)!;
  const session = issueSession(userId, params.deviceLabel);
  return { user, ...session, isNewUser };
}

export async function loginWithGoogle(params: {
  idToken?: string;
  demoEmail?: string;
  demoName?: string;
  deviceLabel?: string;
}): Promise<{ user: UserRecord; token: string; expiresAt: string; isNewUser: boolean; mode: 'live' | 'demo' }> {
  if (config.oauth.googleClientId && params.idToken) {
    const resp = await fetch(
      `https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(params.idToken)}`
    );
    if (!resp.ok) {
      throw new AuthError('Google-Anmeldung konnte nicht verifiziert werden.', 401);
    }
    const payload = (await resp.json()) as {
      sub?: string;
      aud?: string;
      email?: string;
      name?: string;
      picture?: string;
    };
    if (payload.aud !== config.oauth.googleClientId || !payload.sub) {
      throw new AuthError('Ungültiges Google-Token für diese App.', 401);
    }
    const result = upsertOAuthUser({
      provider: 'google',
      subject: payload.sub,
      email: payload.email ?? null,
      displayName: payload.name ?? 'Google-Nutzer',
      avatarUrl: payload.picture ?? null,
      deviceLabel: params.deviceLabel,
    });
    return { ...result, mode: 'live' };
  }

  const email = normalizeEmail(params.demoEmail || 'google.demo@veraki.de');
  const displayName = params.demoName?.trim() || 'Max Muster (Google)';
  const result = upsertOAuthUser({
    provider: 'google',
    subject: `demo-google-${email}`,
    email,
    displayName,
    deviceLabel: params.deviceLabel,
  });
  return { ...result, mode: 'demo' };
}

export async function loginWithFacebook(params: {
  accessToken?: string;
  demoEmail?: string;
  demoName?: string;
  deviceLabel?: string;
}): Promise<{ user: UserRecord; token: string; expiresAt: string; isNewUser: boolean; mode: 'live' | 'demo' }> {
  if (config.oauth.facebookAppId && config.oauth.facebookAppSecret && params.accessToken) {
    const appToken = `${config.oauth.facebookAppId}|${config.oauth.facebookAppSecret}`;
    const debugResp = await fetch(
      `https://graph.facebook.com/debug_token?input_token=${encodeURIComponent(
        params.accessToken
      )}&access_token=${encodeURIComponent(appToken)}`
    );
    if (!debugResp.ok) {
      throw new AuthError('Facebook-Anmeldung konnte nicht geprüft werden.', 401);
    }
    const debugData = (await debugResp.json()) as {
      data?: { is_valid?: boolean; user_id?: string; app_id?: string };
    };
    if (!debugData.data?.is_valid || debugData.data.app_id !== config.oauth.facebookAppId) {
      throw new AuthError('Ungültiges Facebook-Token.', 401);
    }

    const meResp = await fetch(
      `https://graph.facebook.com/me?fields=id,name,email,picture&access_token=${encodeURIComponent(
        params.accessToken
      )}`
    );
    if (!meResp.ok) {
      throw new AuthError('Facebook-Profil konnte nicht geladen werden.', 401);
    }
    const me = (await meResp.json()) as {
      id: string;
      name?: string;
      email?: string;
      picture?: { data?: { url?: string } };
    };

    const result = upsertOAuthUser({
      provider: 'facebook',
      subject: me.id,
      email: me.email ?? null,
      displayName: me.name ?? 'Facebook-Nutzer',
      avatarUrl: me.picture?.data?.url ?? null,
      deviceLabel: params.deviceLabel,
    });
    return { ...result, mode: 'live' };
  }

  const email = normalizeEmail(params.demoEmail || 'facebook.demo@veraki.de');
  const displayName = params.demoName?.trim() || 'Lena Beispiel (Facebook)';
  const result = upsertOAuthUser({
    provider: 'facebook',
    subject: `demo-facebook-${email}`,
    email,
    displayName,
    deviceLabel: params.deviceLabel,
  });
  return { ...result, mode: 'demo' };
}

export function getAuthProviderLabel(provider: AuthProviderType): string {
  switch (provider) {
    case 'google':
      return 'Google';
    case 'facebook':
      return 'Facebook';
    case 'phone':
      return 'Telefonnummer';
    case 'email':
    default:
      return 'E-Mail';
  }
}

export class AuthError extends Error {
  status: number;
  constructor(message: string, status = 400) {
    super(message);
    this.status = status;
  }
}
