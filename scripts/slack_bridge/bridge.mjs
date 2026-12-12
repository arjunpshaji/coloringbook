#!/usr/bin/env node
/**
 * Real-time Slack Socket Mode bridge for Antigravity (`agentapi`).
 * Zero external npm dependencies (requires Node.js >= 22 for built-in WebSocket & fetch).
 *
 * Environment variables:
 *   SLACK_APP_TOKEN    Required (xapp-... with connections:write scope)
 *   SLACK_BOT_TOKEN    Required (xoxb-... bot token)
 *   SLACK_CHANNEL_ID   Optional (default: C0CRWG0H1HA for #all-coloring-book-app)
 *   ALLOWED_USER_ID    Optional Slack user ID allowlist (recommended)
 *   REPO_PATH          Optional (default: /Users/arjun/coloring_book_app)
 *   AGENTAPI_BIN       Optional (default: /Users/arjun/.gemini/antigravity/bin/agentapi)
 *   AGENT_MODEL        Optional (default: flash)
 */

import { execFile } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import process from 'node:process';
import { promisify } from 'node:util';
import { loadLocalEnvFile, postSlackMessage } from './notify.mjs';

loadLocalEnvFile();

const execFileAsync = promisify(execFile);

const SLACK_APP_TOKEN = process.env.SLACK_APP_TOKEN;
const SLACK_BOT_TOKEN = process.env.SLACK_BOT_TOKEN;
const SLACK_CHANNEL_ID = process.env.SLACK_CHANNEL_ID || 'C0CRWG0H1HA';
const ALLOWED_USER_ID = process.env.ALLOWED_USER_ID || '';
const REPO_PATH = process.env.REPO_PATH || '/Users/arjun/coloring_book_app';
const AGENTAPI_BIN =
  process.env.AGENTAPI_BIN || '/Users/arjun/.gemini/antigravity/bin/agentapi';
const AGENT_MODEL = process.env.AGENT_MODEL || 'flash';

const STATE_DIR = path.join(os.homedir(), '.coloringbook-slack-bridge');
const THREADS_FILE = path.join(STATE_DIR, 'threads.json');
const MAX_TRACKED_THREADS = 200;

if (!SLACK_APP_TOKEN || !SLACK_BOT_TOKEN) {
  console.error(
    'Both SLACK_APP_TOKEN (xapp-...) and SLACK_BOT_TOKEN (xoxb-...) are required.',
  );
  process.exit(1);
}

if (!process.env.ANTIGRAVITY_LS_ADDRESS) {
  console.warn(
    'Warning: ANTIGRAVITY_LS_ADDRESS is not set. Run bridge.mjs as an Antigravity sidecar so agentapi can reach Antigravity.',
  );
}

function loadThreads() {
  try {
    if (!fs.existsSync(THREADS_FILE)) return {};
    return JSON.parse(fs.readFileSync(THREADS_FILE, 'utf8'));
  } catch {
    return {};
  }
}

function saveThreads(threads) {
  fs.mkdirSync(STATE_DIR, { recursive: true });
  const entries = Object.entries(threads).slice(-MAX_TRACKED_THREADS);
  const trimmed = Object.fromEntries(entries);
  for (const key of Object.keys(threads)) {
    if (!(key in trimmed)) delete threads[key];
  }
  fs.writeFileSync(THREADS_FILE, JSON.stringify(trimmed, null, 2));
}

function extractConversationId(output) {
  const uuidMatch = output.match(
    /[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/i,
  );
  return uuidMatch ? uuidMatch[0] : null;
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
  if (ALLOWED_USER_ID && event.user !== ALLOWED_USER_ID) return;

  const text = (event.text || '').trim();
  if (!text) return;

  const channelId = event.channel || SLACK_CHANNEL_ID;
  const threadTs = event.thread_ts || event.ts;
  const isThreadReply = Boolean(event.thread_ts && event.thread_ts !== event.ts);

  await enqueueForThread(threadTs, async () => {
    const existingConvId = threads[threadTs];

    if (existingConvId) {
      console.log(`Routing thread reply (${threadTs}) -> conversation ${existingConvId}`);
      try {
        await execFileAsync(AGENTAPI_BIN, [
          'send-message',
          '--as-user',
          existingConvId,
          text,
        ]);
      } catch (err) {
        // Fallback if invoked outside sidecar context where --as-user is restricted.
        console.warn(`--as-user failed (${err.message}); retrying standard send-message`);
        await execFileAsync(AGENTAPI_BIN, ['send-message', existingConvId, text]);
      }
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

    await postSlackMessage({
      token: SLACK_BOT_TOKEN,
      channel: channelId,
      threadTs,
      text: `Starting Antigravity task for: "${text.slice(0, 120)}"\nI'll post the PR link and CodeRabbit summary here for your merge approval.`,
    });

    const { stdout, stderr } = await execFileAsync(AGENTAPI_BIN, [
      'new-conversation',
      `--model=${AGENT_MODEL}`,
      `--title=${shortTitle}`,
      prompt,
    ]);

    const convId = extractConversationId(`${stdout}\n${stderr}`);
    if (convId) {
      threads[threadTs] = convId;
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
