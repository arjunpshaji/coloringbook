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
import { pathToFileURL } from 'node:url';

export function loadLocalEnvFile() {
  const envPath = path.join(os.homedir(), '.coloringbook-slack-bridge', '.env');
  if (!fs.existsSync(envPath)) return;
  const lines = fs.readFileSync(envPath, 'utf8').split(/\r?\n/);
  for (const rawLine of lines) {
    const line = rawLine.trim();
    if (!line || line.startsWith('#')) continue;
    const eq = line.indexOf('=');
    if (eq <= 0) continue;
    const key = line.slice(0, eq).trim();
    let val = line.slice(eq + 1).trim();
    if (
      (val.startsWith('"') && val.endsWith('"')) ||
      (val.startsWith("'") && val.endsWith("'"))
    ) {
      val = val.slice(1, -1);
    }
    if (key && !(key in process.env)) {
      process.env[key] = val;
    }
  }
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
  const response = await fetch('https://slack.com/api/chat.postMessage', {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json; charset=utf-8',
    },
    body: JSON.stringify({
      channel,
      text,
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
  const { channel = process.env.SLACK_CHANNEL_ID || 'C0CRWG0H1HA', thread, text } = parseArgs(process.argv);

  if (!token) {
    console.error('Missing SLACK_BOT_TOKEN environment variable.');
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
