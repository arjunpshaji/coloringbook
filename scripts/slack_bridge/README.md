# Slack Remote Bridge (`#all-coloring-book-app`)

Real-time two-way Slack Socket Mode bridge for Antigravity (`agentapi`) + GitHub PR + CodeRabbit + user merge approval.

## 1. Create the Slack App (2 minutes, Free)
1. Open [api.slack.com/apps](https://api.slack.com/apps) → **Create New App** → **From a manifest**.
2. Select the **Coloring Book App** workspace and paste [`slack-app-manifest.yaml`](slack-app-manifest.yaml).
3. Go to **Basic Information → App-Level Tokens → Generate Token and Scopes**:
   - Name: `socket-token`, Scope: `connections:write` → copy **`xapp-...` (`SLACK_APP_TOKEN`)**.
4. Go to **OAuth & Permissions → Install to Workspace** → copy **`xoxb-...` (`SLACK_BOT_TOKEN`)**.
5. In Slack, invite `@ColoringBot` to `#all-coloring-book-app`:
   ```text
   /invite @ColoringBot
   ```

## 2. Save Tokens & Variables Locally (No Terminal Needed Afterward)
Copy the repo's [`.env.example`](../../.env.example) to `.env` only if `.env` does not already exist (to preserve existing app settings), for non-authority defaults (`AGENT_MODEL`, etc.). Store Slack tokens plus authority settings (`SLACK_CHANNEL_ID`, `ALLOWED_USER_IDS`, `AGENTAPI_BIN`, `REPO_PATH`) in `~/.coloringbook-slack-bridge/.env` with `0600` permissions (never commit `.env` files):
```bash
[ -f .env ] || cp .env.example .env
mkdir -p ~/.coloringbook-slack-bridge
if [ ! -f ~/.coloringbook-slack-bridge/.env ]; then
  cat << 'EOF' > ~/.coloringbook-slack-bridge/.env
SLACK_APP_TOKEN=xapp-...
SLACK_BOT_TOKEN=xoxb-...
SLACK_CHANNEL_ID=C0CRWG0H1HA
ALLOWED_USER_IDS=U0123456789
EOF
fi
chmod 600 ~/.coloringbook-slack-bridge/.env
```

## 3. Enable the Antigravity Sidecar
Enable **Slack Coloring Remote** (`slack-coloring-remote`) in Antigravity's **Automations** dashboard.
Running it as an Antigravity sidecar keeps it alive in the background with **no Terminal window open**, and automatically provides `ANTIGRAVITY_LS_ADDRESS` and `ANTIGRAVITY_CSRF_TOKEN` so `agentapi` works seamlessly.

## 4. End-to-End Loop
1. Post a feature/fix request in `#all-coloring-book-app`.
2. `bridge.mjs` launches an Antigravity conversation in `/Users/arjun/coloring_book_app`.
3. The agent edits code on a feature branch, runs `flutter analyze` + `flutter test`, opens a PR (`gh pr create`), checks CodeRabbit, and posts the summary + PR link to your Slack thread via [`notify.mjs`](notify.mjs).
4. Reply `approve` (or `merge`) in that Slack thread → routed back to the conversation via `agentapi send-message` → agent runs `gh pr merge` and confirms in Slack.
