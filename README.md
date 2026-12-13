# Color Studio (`coloring_book_app`)

Standalone SVG vector-region coloring book app built with Flutter.

## Environment Variables (`.env`)

Configuration variables are documented in [`.env.example`](.env.example).

1. Create your local `.env` (gitignored):
   ```bash
   cp .env.example .env
   ```
2. Run or build Flutter with `--dart-define-from-file=.env`:
   ```bash
   flutter run --dart-define-from-file=.env
   ```
3. Store sensitive Slack bridge tokens (`SLACK_APP_TOKEN`, `SLACK_BOT_TOKEN`) in `~/.coloringbook-slack-bridge/.env` with `chmod 600` (see [`scripts/slack_bridge/README.md`](scripts/slack_bridge/README.md)).

## Verification

```bash
flutter analyze
flutter test
```
