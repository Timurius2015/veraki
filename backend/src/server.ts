import fs from 'node:fs';
import path from 'node:path';
import cors from 'cors';
import express, { type NextFunction, type Request, type Response } from 'express';
import { z } from 'zod';
import {
  AuthError,
  extractBearerToken,
  loginWithEmail,
  loginWithFacebook,
  loginWithGoogle,
  registerWithEmail,
  requestPhoneOtp,
  requireAuth,
  revokeSessionByToken,
  verifyPhoneOtp,
  type AuthenticatedRequest,
} from './auth.js';
import {
  ALL_PROVIDER_IDS,
  config,
  getAuthProviderStatus,
  getProviderCatalog,
  type ProviderId,
} from './config.js';
import {
  createConversation,
  deleteConversation,
  getConversationForUser,
  insertAssistantMessage,
  insertUserMessage,
  listConversations,
  listMessages,
  renameConversation,
  updateUserPreferences,
} from './db.js';
import { evaluateAndSelectBest } from './evaluator.js';
import { proofreadAnswer } from './proofreader.js';
import { queryProvidersInParallel } from './providers/index.js';

const app = express();
app.use(cors({ origin: true, credentials: true }));
app.use(express.json({ limit: '1mb' }));

function sendError(res: Response, err: unknown): void {
  if (err instanceof AuthError) {
    res.status(err.status).json({ error: err.message });
    return;
  }
  if (err instanceof z.ZodError) {
    const first = err.issues[0]?.message || 'Ungültige Eingabe.';
    res.status(400).json({ error: first, issues: err.issues });
    return;
  }
  console.error('[VeraKI API Error]', err);
  res.status(500).json({
    error: err instanceof Error ? err.message : 'Interner Serverfehler.',
  });
}

function buildTitleFromPrompt(prompt: string): string {
  const cleaned = prompt.trim().replace(/\s+/g, ' ');
  if (cleaned.length <= 46) return cleaned || 'Neuer Chat';
  return `${cleaned.slice(0, 46).trim()}…`;
}

// ── Public Health & Metadata ───────────────────────────────────────────────

app.get('/api/health', (_req, res) => {
  res.json({
    ok: true,
    service: 'veraki-backend',
    version: '1.0.0',
    minAndroidApi: 24,
    minAndroidVersion: 'Android 7.0 (Nougat)',
    timestamp: new Date().toISOString(),
  });
});

app.get('/api/meta', (_req, res) => {
  res.json({
    providers: getProviderCatalog(),
    authProviders: getAuthProviderStatus(),
    proofreader: {
      enabled: true,
      engine: config.languagetool.url ? 'languagetool+internal-de' : 'internal-de',
    },
  });
});

// ── Authentication Routes ──────────────────────────────────────────────────

const registerSchema = z.object({
  displayName: z.string().trim().min(2, 'Bitte gib deinen Namen ein.').max(80),
  email: z.string().trim().email('Bitte gib eine gültige E-Mail-Adresse ein.'),
  password: z.string().min(8, 'Das Passwort muss mindestens 8 Zeichen lang sein.').max(128),
  deviceLabel: z.string().optional(),
});

app.post('/api/auth/register', (req, res) => {
  try {
    const data = registerSchema.parse(req.body);
    const result = registerWithEmail(data);
    res.status(201).json(result);
  } catch (err) {
    sendError(res, err);
  }
});

const loginSchema = z.object({
  email: z.string().trim().email('Bitte gib eine gültige E-Mail-Adresse ein.'),
  password: z.string().min(1, 'Bitte gib dein Passwort ein.'),
  deviceLabel: z.string().optional(),
});

app.post('/api/auth/login', (req, res) => {
  try {
    const data = loginSchema.parse(req.body);
    const result = loginWithEmail(data);
    res.json(result);
  } catch (err) {
    sendError(res, err);
  }
});

const requestOtpSchema = z.object({
  phone: z.string().trim().min(6, 'Bitte gib eine gültige Telefonnummer ein.'),
});

app.post('/api/auth/phone/request-otp', async (req, res) => {
  try {
    const data = requestOtpSchema.parse(req.body);
    const result = await requestPhoneOtp(data.phone);
    res.json(result);
  } catch (err) {
    sendError(res, err);
  }
});

const verifyOtpSchema = z.object({
  phone: z.string().trim().min(6, 'Bitte gib eine gültige Telefonnummer ein.'),
  code: z.string().trim().regex(/^\d{6}$/, 'Der SMS-Code muss 6 Ziffern haben.'),
  displayName: z.string().trim().max(80).optional(),
  deviceLabel: z.string().optional(),
});

app.post('/api/auth/phone/verify-otp', (req, res) => {
  try {
    const data = verifyOtpSchema.parse(req.body);
    const result = verifyPhoneOtp(data);
    res.json(result);
  } catch (err) {
    sendError(res, err);
  }
});

const oauthGoogleSchema = z.object({
  idToken: z.string().optional(),
  demoEmail: z.string().email().optional(),
  demoName: z.string().trim().max(80).optional(),
  deviceLabel: z.string().optional(),
});

app.post('/api/auth/google', async (req, res) => {
  try {
    const data = oauthGoogleSchema.parse(req.body ?? {});
    const result = await loginWithGoogle(data);
    res.json(result);
  } catch (err) {
    sendError(res, err);
  }
});

const oauthFacebookSchema = z.object({
  accessToken: z.string().optional(),
  demoEmail: z.string().email().optional(),
  demoName: z.string().trim().max(80).optional(),
  deviceLabel: z.string().optional(),
});

app.post('/api/auth/facebook', async (req, res) => {
  try {
    const data = oauthFacebookSchema.parse(req.body ?? {});
    const result = await loginWithFacebook(data);
    res.json(result);
  } catch (err) {
    sendError(res, err);
  }
});

app.post('/api/auth/logout', (req, res) => {
  const token = extractBearerToken(req);
  if (token) revokeSessionByToken(token);
  res.json({ ok: true });
});

// ── Authenticated Profile & Settings ───────────────────────────────────────

app.get('/api/me', requireAuth, (req: AuthenticatedRequest, res) => {
  res.json({
    user: req.user,
    providers: getProviderCatalog(),
  });
});

const updateMeSchema = z.object({
  displayName: z.string().trim().min(2).max(80).optional(),
  preferredProviders: z
    .array(z.enum(['lovable', 'chatgpt', 'claude', 'deepseek']))
    .min(1, 'Mindestens ein KI-Modell muss aktiv bleiben.')
    .optional(),
  autoProofread: z.boolean().optional(),
});

app.patch('/api/me', requireAuth, (req: AuthenticatedRequest, res) => {
  try {
    const data = updateMeSchema.parse(req.body);
    const updated = updateUserPreferences(req.user!.id, data);
    res.json({ user: updated });
  } catch (err) {
    sendError(res, err);
  }
});

// ── Conversations & Synced History (Auth Required) ─────────────────────────

app.get('/api/conversations', requireAuth, (req: AuthenticatedRequest, res) => {
  const conversations = listConversations(req.user!.id);
  res.json({ conversations });
});

const createConversationSchema = z.object({
  title: z.string().trim().max(80).optional(),
});

app.post('/api/conversations', requireAuth, (req: AuthenticatedRequest, res) => {
  try {
    const data = createConversationSchema.parse(req.body ?? {});
    const conversation = createConversation(req.user!.id, data.title || 'Neuer Chat');
    res.status(201).json({ conversation });
  } catch (err) {
    sendError(res, err);
  }
});

const renameSchema = z.object({
  title: z.string().trim().min(1, 'Bitte gib einen Titel ein.').max(80),
});

app.patch('/api/conversations/:id', requireAuth, (req: AuthenticatedRequest, res) => {
  try {
    const id = String(req.params.id);
    const data = renameSchema.parse(req.body);
    const ok = renameConversation(id, req.user!.id, data.title);
    if (!ok) {
      res.status(404).json({ error: 'Chat nicht gefunden.' });
      return;
    }
    res.json({ ok: true });
  } catch (err) {
    sendError(res, err);
  }
});

app.delete('/api/conversations/:id', requireAuth, (req: AuthenticatedRequest, res) => {
  const id = String(req.params.id);
  const ok = deleteConversation(id, req.user!.id);
  if (!ok) {
    res.status(404).json({ error: 'Chat nicht gefunden.' });
    return;
  }
  res.json({ ok: true });
});

app.get('/api/conversations/:id/messages', requireAuth, (req: AuthenticatedRequest, res) => {
  const id = String(req.params.id);
  const conversation = getConversationForUser(id, req.user!.id);
  if (!conversation) {
    res.status(404).json({ error: 'Chat nicht gefunden.' });
    return;
  }
  const messages = listMessages(conversation.id);
  res.json({ conversation, messages });
});

// ── Multi-AI Query + Best-Answer Selection + Proofreading Pipeline ─────────

const sendMessageSchema = z.object({
  content: z.string().trim().min(1, 'Bitte gib eine Nachricht ein.').max(8000),
  providers: z
    .array(z.enum(['lovable', 'chatgpt', 'claude', 'deepseek']))
    .min(1)
    .optional(),
  autoProofread: z.boolean().optional(),
});

async function runMultiAiPipeline(params: {
  conversationId: string;
  userId: string;
  prompt: string;
  providers: ProviderId[];
  autoProofread: boolean;
}) {
  const existingMessages = listMessages(params.conversationId);
  const history = existingMessages.slice(-10).map((m) => ({
    role: m.role,
    content: m.content,
  }));

  // Auto-title conversation on first message
  if (existingMessages.length === 0) {
    renameConversation(params.conversationId, params.userId, buildTitleFromPrompt(params.prompt));
  }

  const userMessage = insertUserMessage(params.conversationId, params.prompt);

  // Step 1: Query all active AI models in parallel
  const rawRuns = await queryProvidersInParallel(params.providers, params.prompt, history);

  // Step 2: Evaluate all responses & select the most reliable answer
  const { winner, evaluatedRuns, consensusScore, selectionReason } = evaluateAndSelectBest(
    params.prompt,
    rawRuns
  );

  // Step 3: Proofread & auto-correct spelling/grammar/punctuation before delivering
  const proofread = await proofreadAnswer(winner.text, params.autoProofread);

  // Step 4: Persist verified answer tied to the user's account
  const assistantMessage = insertAssistantMessage({
    conversationId: params.conversationId,
    content: proofread.correctedText,
    rawWinnerContent: winner.text,
    winnerProviderId: winner.providerId,
    winnerProviderName: winner.providerName,
    consensusScore,
    selectionReason,
    proofread,
    providerRuns: evaluatedRuns,
  });

  const conversation = getConversationForUser(params.conversationId, params.userId);
  return { conversation, userMessage, assistantMessage };
}

app.post('/api/conversations/:id/messages', requireAuth, async (req: AuthenticatedRequest, res) => {
  try {
    const id = String(req.params.id);
    const conversation = getConversationForUser(id, req.user!.id);
    if (!conversation) {
      res.status(404).json({ error: 'Chat nicht gefunden.' });
      return;
    }
    const data = sendMessageSchema.parse(req.body);
    const activeProviders =
      data.providers && data.providers.length > 0
        ? data.providers
        : req.user!.preferredProviders.length > 0
        ? req.user!.preferredProviders
        : ALL_PROVIDER_IDS;
    const autoProofread =
      data.autoProofread !== undefined ? data.autoProofread : req.user!.autoProofread;

    const result = await runMultiAiPipeline({
      conversationId: conversation.id,
      userId: req.user!.id,
      prompt: data.content,
      providers: activeProviders,
      autoProofread,
    });

    res.status(201).json(result);
  } catch (err) {
    sendError(res, err);
  }
});

const quickChatSchema = sendMessageSchema.extend({
  conversationId: z.string().uuid().optional(),
});

app.post('/api/chat', requireAuth, async (req: AuthenticatedRequest, res) => {
  try {
    const data = quickChatSchema.parse(req.body);
    let conversation = data.conversationId
      ? getConversationForUser(data.conversationId, req.user!.id)
      : null;

    if (!conversation) {
      conversation = createConversation(req.user!.id, buildTitleFromPrompt(data.content));
    }

    const activeProviders =
      data.providers && data.providers.length > 0
        ? data.providers
        : req.user!.preferredProviders;
    const autoProofread =
      data.autoProofread !== undefined ? data.autoProofread : req.user!.autoProofread;

    const result = await runMultiAiPipeline({
      conversationId: conversation.id,
      userId: req.user!.id,
      prompt: data.content,
      providers: activeProviders,
      autoProofread,
    });

    res.status(201).json(result);
  } catch (err) {
    sendError(res, err);
  }
});

// ── Optional Static Flutter Web App Hosting ────────────────────────────────

if (config.serveWeb && fs.existsSync(config.webBuildDir)) {
  app.use(express.static(config.webBuildDir));
  app.get('*', (req: Request, res: Response, next: NextFunction) => {
    if (req.path.startsWith('/api/')) {
      next();
      return;
    }
    const indexPath = path.join(config.webBuildDir, 'index.html');
    if (fs.existsSync(indexPath)) {
      res.sendFile(indexPath);
    } else {
      next();
    }
  });
}

app.use('/api/*', (_req, res) => {
  res.status(404).json({ error: 'API-Endpunkt nicht gefunden.' });
});

app.listen(config.port, config.host, () => {
  console.log(`VeraKI Backend läuft auf http://${config.host}:${config.port}`);
  console.log(`Datenbank: ${config.databasePath}`);
  console.log(
    `KI-Anbieter: ${getProviderCatalog()
      .map((p) => `${p.name} (${p.configured ? 'LIVE' : 'DEMO'})`)
      .join(' · ')}`
  );
  if (config.serveWeb && fs.existsSync(config.webBuildDir)) {
    console.log(`Flutter Web App wird ausgeliefert aus: ${config.webBuildDir}`);
  }
});
