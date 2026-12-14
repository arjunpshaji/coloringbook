#!/usr/bin/env node
/**
 * Posts a message (or thread reply) to Slack via Slack Web API `chat.postMessage`.
 * Usage:
 *   SLACK_BOT_TOKEN=xoxb-... node scripts/slack_bridge/notify.mjs --channel C0CRWG0H1HA [--thread 1234.5678] --text "Message"
 */

import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import process from 'node:process';
import { fileURLToPath, pathToFileURL } from 'node:url';

const VALID_ENV_KEY = /^[A-Z_][A-Z0-9_]*$/;
const BLOCKED_ENV_KEYS = new Set([
  'PATH',
  'HOME',
  'NODE_OPTIONS',
  'NODE_EXTRA_CA_CERTS',
  'LD_PRELOAD',
  'LD_LIBRARY_PATH',
  'DYLD_INSERT_LIBRARIES',
  'DYLD_LIBRARY_PATH',
]);

const VALID_CHANNEL_ID = /^[CGD][A-Z0-9]{6,}$/;
const VALID_THREAD_TS = /^\d+\.\d+$/;
// Only non-authority settings may be loaded from the repository checkout's .env.
const REPO_ENV_ALLOWLIST = new Set([
  'AGENT_MODEL',
  'MAX_TRACKED_THREADS',
  'MAX_USER_TEXT_CHARS',
  'SLACK_API_TIMEOUT_MS',
]);

function parseAndApplyEnvFile(envPath, { allowedKeys = null } = {}) {
  if (!fs.existsSync(envPath)) return;
  const lines = fs.readFileSync(envPath, 'utf8').split(/\r?\n/);
  for (const rawLine of lines) {
    const line = rawLine.trim();
    if (!line || line.startsWith('#')) continue;
    const eq = line.indexOf('=');
    if (eq <= 0) continue;
    const key = line.slice(0, eq).trim();
    if (!VALID_ENV_KEY.test(key) || BLOCKED_ENV_KEYS.has(key)) continue;
    if (allowedKeys && !allowedKeys.has(key)) continue;

    let val = line.slice(eq + 1).trim();
    if (
      (val.startsWith('"') && val.endsWith('"') && val.length >= 2) ||
      (val.startsWith("'") && val.endsWith("'") && val.length >= 2)
    ) {
      val = val.slice(1, -1);
    }
    if (!(key in process.env)) {
      process.env[key] = val;
    }
  }
}

export function loadLocalEnvFile() {
  const userEnvPath = path.join(os.homedir(), '.coloringbook-slack-bridge', '.env');
  const repoEnvPath = path.resolve(
    path.dirname(fileURLToPath(import.meta.url)),
    '..',
    '..',
    '.env',
  );
  // Load user secrets/authority config first; repo .env only supplies non-authority defaults.
  parseAndApplyEnvFile(userEnvPath);
  parseAndApplyEnvFile(repoEnvPath, { allowedKeys: REPO_ENV_ALLOWLIST });
}

export function getSlackTimeoutMs() {
  const parsed = Number.parseInt(process.env.SLACK_API_TIMEOUT_MS || '15000', 10);
  if (!Number.isFinite(parsed)) return 15000;
  return Math.min(Math.max(parsed, 1000), 60000);
}

function parseArgs(argv) {
  const args = {};
  for (let i = 2; i < argv.length; i++) {
    const flag = argv[i];
    if (flag === '--channel' && argv[i + 1]) {
      args.channel = argv[++i];
    } else if (flag === '--thread' && argv[i + 1]) {
      args.thread = argv[++i];
    } else if (flag === '--text' && argv[i + 1]) {
      args.text = argv[++i];
    }
  }
  return args;
}

export async function postSlackMessage({ token, channel, threadTs, text }) {
  if (!VALID_CHANNEL_ID.test(channel)) {
    throw new Error(`Invalid Slack channel ID: ${channel}`);
  }
  if (threadTs && !VALID_THREAD_TS.test(threadTs)) {
    throw new Error(`Invalid Slack thread timestamp: ${threadTs}`);
  }

  const response = await fetch('https://slack.com/api/chat.postMessage', {
    method: 'POST',
    signal: AbortSignal.timeout(getSlackTimeoutMs()),
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json; charset=utf-8',
    },
    body: JSON.stringify({
      channel,
      text: String(text).slice(0, 39000),
      ...(threadTs ? { thread_ts: threadTs } : {}),
    }),
  });

  const data = await response.json();
  if (!response.ok || !data.ok) {
    throw new Error(`Slack chat.postMessage failed: ${data.error || response.status}`);
  }
  return data;
}

const isMain =
  process.argv[1] &&
  import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href;
if (isMain) {
  loadLocalEnvFile();
  const token = process.env.SLACK_BOT_TOKEN;
  const { channel = process.env.SLACK_CHANNEL_ID, thread, text } = parseArgs(process.argv);

  if (!token) {
    console.error('Missing SLACK_BOT_TOKEN environment variable.');
    process.exit(1);
  }
  if (!channel) {
    console.error('Missing --channel argument or trusted SLACK_CHANNEL_ID.');
    process.exit(1);
  }
  if (!text) {
    console.error('Missing --text argument.');
    process.exit(1);
  }

  postSlackMessage({ token, channel, threadTs: thread, text })
    .then((res) => {
      console.log(JSON.stringify({ ok: true, channel: res.channel, ts: res.ts }));
    })
    .catch((err) => {
      console.error(err.message);
      process.exit(1);
    });
}
