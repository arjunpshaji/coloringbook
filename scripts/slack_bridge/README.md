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

## 2. Run the Bridge
```bash
export SLACK_APP_TOKEN="xapp-..."
export SLACK_BOT_TOKEN="xoxb-..."
export SLACK_CHANNEL_ID="C0CRWG0H1HA"
# Optional: restrict triggers to your Slack Member ID (e.g. U01234567)
# export ALLOWED_USER_ID="U..."

node /Users/arjun/coloring_book_app/scripts/slack_bridge/bridge.mjs
```

## 3. End-to-End Loop
1. Post a feature/fix request in `#all-coloring-book-app`.
2. `bridge.mjs` launches an Antigravity conversation in `/Users/arjun/coloring_book_app`.
3. The agent edits code on a feature branch, runs `flutter analyze` + `flutter test`, opens a PR (`gh pr create`), checks CodeRabbit, and posts the summary + PR link to your Slack thread.
4. Reply `approve` (or `merge`) in that Slack thread → routed back to the conversation via `agentapi send-message` → agent runs `gh pr merge` and confirms in Slack.
