#!/usr/bin/env node
/**
 * Real-time Slack Socket Mode bridge for Antigravity (`agentapi`).
 * Zero external npm dependencies (requires Node.js >= 22 for built-in WebSocket & fetch).
 *
 * Environment variables (loaded from ~/.coloringbook-slack-bridge/.env and repo .env):
 *   SLACK_APP_TOKEN       Required (xapp-... with connections:write scope)
 *   SLACK_BOT_TOKEN       Required (xoxb-... bot token)
 *   SLACK_CHANNEL_ID      Optional (default: C0CRWG0H1HA for #all-coloring-book-app)
 *   ALLOWED_USER_IDS      Optional comma-separated Slack user ID allowlist (recommended)
 *   ALLOWED_USER_ID       Optional single Slack user ID (legacy alias)
 *   REPO_PATH             Optional (default: /Users/arjun/coloring_book_app)
 *   AGENTAPI_BIN          Optional (default: /Users/arjun/.gemini/antigravity/bin/agentapi)
 *   AGENT_MODEL           Optional (default: flash)
 *   MAX_TRACKED_THREADS   Optional (default: 200)
 *   MAX_USER_TEXT_CHARS   Optional (default: 4000)
 *   SLACK_API_TIMEOUT_MS  Optional (default: 15000)
 */

import { execFile } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import process from 'node:process';
import { promisify } from 'node:util';
import { getSlackTimeoutMs, loadLocalEnvFile, postSlackMessage } from './notify.mjs';

loadLocalEnvFile();

const execFileAsync = promisify(execFile);

const SLACK_APP_TOKEN = process.env.SLACK_APP_TOKEN;
const SLACK_BOT_TOKEN = process.env.SLACK_BOT_TOKEN;
const SLACK_CHANNEL_ID = process.env.SLACK_CHANNEL_ID || 'C0CRWG0H1HA';
const REPO_PATH = process.env.REPO_PATH || '/Users/arjun/coloring_book_app';
const AGENTAPI_BIN =
  process.env.AGENTAPI_BIN || '/Users/arjun/.gemini/antigravity/bin/agentapi';
const AGENT_MODEL = process.env.AGENT_MODEL || 'flash';
const MAX_TRACKED_THREADS = clampInt(process.env.MAX_TRACKED_THREADS, 200, 200, 2000);
const MAX_USER_TEXT_CHARS = clampInt(process.env.MAX_USER_TEXT_CHARS, 4000, 100, 20000);
const AGENTAPI_TIMEOUT_MS = 120000;

const STATE_DIR = path.join(os.homedir(), '.coloringbook-slack-bridge');
const THREADS_FILE = path.join(STATE_DIR, 'threads.json');
const VALID_THREAD_TS = /^\d+\.\d+$/;
const VALID_USER_ID = /^[UW][A-Z0-9]{6,}$/;
const UUID_REGEX = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function parseUserAllowlist(raw) {
  if (typeof raw !== 'string') return { configured: false, ids: new Set() };
  const trimmed = raw.trim();
  if (!trimmed) return { configured: false, ids: new Set() };
  const ids = new Set(
    trimmed
      .split(',')
      .map((id) => id.trim())
      .filter((id) => VALID_USER_ID.test(id)),
  );
  return { configured: true, ids };
}

const pluralAllowlist = parseUserAllowlist(process.env.ALLOWED_USER_IDS);
const legacyAllowlist = parseUserAllowlist(process.env.ALLOWED_USER_ID);
if (pluralAllowlist.configured && pluralAllowlist.ids.size === 0) {
  console.error(
    'Invalid ALLOWED_USER_IDS: non-empty value contains no valid Slack user IDs.',
  );
  process.exit(1);
}
if (!pluralAllowlist.configured && legacyAllowlist.configured && legacyAllowlist.ids.size === 0) {
  console.error(
    'Invalid ALLOWED_USER_ID: non-empty value is not a valid Slack user ID.',
  );
  process.exit(1);
}
const ALLOWED_USER_IDS = pluralAllowlist.configured
  ? pluralAllowlist.ids
  : legacyAllowlist.ids;

function clampInt(raw, fallback, minVal, maxVal) {
  const parsed = Number.parseInt(raw || '', 10);
  if (!Number.isFinite(parsed)) return fallback;
  return Math.min(Math.max(parsed, minVal), maxVal);
}

if (!SLACK_APP_TOKEN || !SLACK_BOT_TOKEN) {
  console.error(
    'Both SLACK_APP_TOKEN (xapp-...) and SLACK_BOT_TOKEN (xoxb-...) are required.',
  );
  process.exit(1);
}

if (ALLOWED_USER_IDS.size === 0) {
  console.warn(
    'Warning: ALLOWED_USER_IDS is empty; any user in the configured channel can trigger tasks.',
  );
}

if (!process.env.ANTIGRAVITY_LS_ADDRESS) {
  console.warn(
    'Warning: ANTIGRAVITY_LS_ADDRESS is not set. Run bridge.mjs as an Antigravity sidecar so agentapi can reach Antigravity.',
  );
}

function loadThreads() {
  const map = Object.create(null);
  try {
    if (!fs.existsSync(THREADS_FILE)) return map;
    const parsed = JSON.parse(fs.readFileSync(THREADS_FILE, 'utf8'));
    if (parsed && typeof parsed === 'object') {
      for (const [key, val] of Object.entries(parsed)) {
        if (!VALID_THREAD_TS.test(key)) continue;
        if (typeof val === 'string' && UUID_REGEX.test(val)) {
          map[key] = { convId: val, ownerUserId: null, lastActiveAt: 0 };
        } else if (
          val &&
          typeof val === 'object' &&
          typeof val.convId === 'string' &&
          UUID_REGEX.test(val.convId)
        ) {
          const ownerUserId =
            typeof val.ownerUserId === 'string' && VALID_USER_ID.test(val.ownerUserId)
              ? val.ownerUserId
              : null;
          const lastActiveAt =
            typeof val.lastActiveAt === 'number' && Number.isFinite(val.lastActiveAt)
              ? val.lastActiveAt
              : 0;
          map[key] = { convId: val.convId, ownerUserId, lastActiveAt };
        }
      }
    }
  } catch {
    // Return empty map on corrupted state file.
  }
  return map;
}

function saveThreads(threads) {
  fs.mkdirSync(STATE_DIR, { recursive: true, mode: 0o700 });
  const entries = Object.entries(threads);
  const kept = entries.length <= MAX_TRACKED_THREADS
    ? entries
    : entries
        .sort((a, b) => (a[1]?.lastActiveAt || 0) - (b[1]?.lastActiveAt || 0))
        .slice(-MAX_TRACKED_THREADS);
  const trimmed = Object.create(null);
  for (const [k, v] of kept) {
    trimmed[k] = v;
  }
  for (const key of Object.keys(threads)) {
    if (!Object.hasOwn(trimmed, key)) delete threads[key];
  }
  const tmpFile = `${THREADS_FILE}.tmp`;
  fs.writeFileSync(tmpFile, JSON.stringify(trimmed, null, 2), { mode: 0o600 });
  fs.renameSync(tmpFile, THREADS_FILE);
}

function extractConversationId(output) {
  const uuidMatch = output.match(
    /[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/i,
  );
  return uuidMatch ? uuidMatch[0] : null;
}

function sanitizeUserText(rawText) {
  // Strip ASCII control characters (except newline and tab) and cap length.
  return String(rawText || '')
    .replace(/[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/g, '')
    .trim()
    .slice(0, MAX_USER_TEXT_CHARS);
}

function buildTaskPrompt({ userText, channelId, threadTs }) {
  return [
    `Remote Slack request from #all-coloring-book-app (${channelId}, thread_ts=${threadTs}):`,
    `"${userText}"`,
    '',
    `Repository: ${REPO_PATH}`,
    'Follow .agent/workflows/pr-coderabbit-merge.md strictly:',
    '1. Work on a feature branch (create/use one, never commit directly to main).',
    '2. Implement the requested feature or fix.',
    '3. Run verification (`flutter analyze`, `flutter test`, and any relevant Antigravity Flutter/Dart skills).',
    '4. Push the branch and open a PR targeting `main` via `gh pr create`.',
    '5. Wait for CodeRabbit PR review, address valid findings, push fixes, and re-verify tests.',
    `6. Post a concise PR + CodeRabbit + test summary back to Slack using: node ${REPO_PATH}/scripts/slack_bridge/notify.mjs --channel ${channelId} --thread ${threadTs} --text "<summary + Reply approve to merge>" (or Zapier Slack) and STOP to wait for user merge approval.`,
    '7. Only merge the PR (`gh pr merge`) after the user explicitly replies with approval in this thread, then post merge confirmation to the Slack thread.',
  ].join('\n');
}

const threadQueues = new Map();

function enqueueForThread(threadTs, fn) {
  const prev = threadQueues.get(threadTs) || Promise.resolve();
  const next = prev.then(fn, fn).finally(() => {
    if (threadQueues.get(threadTs) === next) {
      threadQueues.delete(threadTs);
    }
  });
  threadQueues.set(threadTs, next);
  return next;
}

async function handleSlackEvent(event, threads) {
  if (!event || event.bot_id || event.subtype) return;
  if (event.type !== 'message' && event.type !== 'app_mention') return;
  if (event.channel && event.channel !== SLACK_CHANNEL_ID) return;
  if (ALLOWED_USER_IDS.size > 0 && !ALLOWED_USER_IDS.has(event.user)) return;

  const text = sanitizeUserText(event.text);
  if (!text) return;

  const channelId = event.channel || SLACK_CHANNEL_ID;
  const threadTs = event.thread_ts || event.ts;
  if (!VALID_THREAD_TS.test(threadTs)) return;
  const isThreadReply = Boolean(event.thread_ts && event.thread_ts !== event.ts);

  await enqueueForThread(threadTs, async () => {
    const existingEntry = Object.hasOwn(threads, threadTs) ? threads[threadTs] : null;

    if (existingEntry) {
      if (existingEntry.ownerUserId && event.user !== existingEntry.ownerUserId) {
        await postSlackMessage({
          token: SLACK_BOT_TOKEN,
          channel: channelId,
          threadTs,
          text: `Only the task initiator (<@${existingEntry.ownerUserId}>) may send replies or approvals in this thread.`,
        });
        return;
      }

      const existingConvId = existingEntry.convId;
      console.log(`Routing thread reply (${threadTs}) -> conversation ${existingConvId}`);
      try {
        await execFileAsync(
          AGENTAPI_BIN,
          ['send-message', '--as-user', existingConvId, text],
          { timeout: AGENTAPI_TIMEOUT_MS },
        );
      } catch (err) {
        if (err.killed || err.code === 'ETIMEDOUT' || err.signal === 'SIGTERM') {
          throw err;
        }
        // Fallback only on non-timeout failure where --as-user is unsupported/restricted.
        console.warn(`--as-user failed (${err.message}); retrying standard send-message`);
        await execFileAsync(
          AGENTAPI_BIN,
          ['send-message', existingConvId, text],
          { timeout: AGENTAPI_TIMEOUT_MS },
        );
      }
      existingEntry.lastActiveAt = Date.now();
      saveThreads(threads);
      return;
    }

    if (isThreadReply) {
      await postSlackMessage({
        token: SLACK_BOT_TOKEN,
        channel: channelId,
        threadTs,
        text: 'No active Antigravity conversation is mapped to this thread (it may have expired or predated this bridge). Please post a new top-level message in #all-coloring-book-app to start a task.',
      });
      return;
    }

    const shortTitle = `Slack: ${text.replace(/\s+/g, ' ').slice(0, 48)}`;
    const prompt = buildTaskPrompt({
      userText: text,
      channelId,
      threadTs,
    });

    try {
      await postSlackMessage({
        token: SLACK_BOT_TOKEN,
        channel: channelId,
        threadTs,
        text: `Starting Antigravity task for: "${text.slice(0, 120)}"\nI'll post the PR link and CodeRabbit summary here for your merge approval.`,
      });
    } catch (err) {
      console.warn(`Failed to post starting notification to Slack: ${err.message}`);
    }

    const { stdout, stderr } = await execFileAsync(
      AGENTAPI_BIN,
      [
        'new-conversation',
        `--model=${AGENT_MODEL}`,
        `--title=${shortTitle}`,
        prompt,
      ],
      { timeout: AGENTAPI_TIMEOUT_MS },
    );

    const convId = extractConversationId(`${stdout}\n${stderr}`);
    if (convId) {
      threads[threadTs] = {
        convId,
        ownerUserId: typeof event.user === 'string' ? event.user : null,
        lastActiveAt: Date.now(),
      };
      saveThreads(threads);
      console.log(`Mapped thread ${threadTs} -> conversation ${convId}`);
    } else {
      console.warn(`Started conversation but could not parse UUID from output: ${stdout}`);
    }
  });
}

async function openSocketUrl() {
  const response = await fetch('https://slack.com/api/apps.connections.open', {
    method: 'POST',
    signal: AbortSignal.timeout(getSlackTimeoutMs()),
    headers: {
      Authorization: `Bearer ${SLACK_APP_TOKEN}`,
      'Content-Type': 'application/x-www-form-urlencoded',
    },
  });
  const data = await response.json();
  if (!response.ok || !data.ok || !data.url) {
    throw new Error(`apps.connections.open failed: ${data.error || response.status}`);
  }
  return data.url;
}

async function connectLoop() {
  const threads = loadThreads();
  const seenEvents = new Set();
  const seenMessages = new Set();

  function trackBounded(set, key) {
    if (!key) return false;
    if (set.has(key)) return true;
    set.add(key);
    if (set.size > 500) {
      const first = set.values().next().value;
      set.delete(first);
    }
    return false;
  }

  while (true) {
    try {
      const wsUrl = await openSocketUrl();
      console.log(`Connected to Slack Socket Mode for channel ${SLACK_CHANNEL_ID}`);

      await new Promise((resolve) => {
        const ws = new WebSocket(wsUrl);

        ws.addEventListener('message', async (msg) => {
          let payload;
          try {
            payload = JSON.parse(String(msg.data));
          } catch {
            return;
          }

          if (payload.envelope_id) {
            ws.send(JSON.stringify({ envelope_id: payload.envelope_id }));
          }

          if (payload.type === 'disconnect') {
            ws.close();
            return;
          }

          if (payload.type === 'events_api' && payload.payload?.event) {
            const ev = payload.payload.event;
            const eventId = payload.payload.event_id;
            const msgKey = ev.channel && ev.ts ? `${ev.channel}:${ev.ts}` : null;
            if (trackBounded(seenEvents, eventId) || trackBounded(seenMessages, msgKey)) {
              return;
            }
            handleSlackEvent(ev, threads).catch((err) => {
              console.error('Failed handling Slack event:', err);
            });
          }
        });

        ws.addEventListener('close', () => resolve());
        ws.addEventListener('error', (err) => {
          console.error('WebSocket error:', err);
          ws.close();
        });
      });
    } catch (err) {
      console.error('Socket Mode connection error:', err.message);
    }

    await new Promise((r) => setTimeout(r, 3000));
  }
}

connectLoop();
