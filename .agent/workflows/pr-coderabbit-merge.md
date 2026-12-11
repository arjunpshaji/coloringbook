---
description: Create changes on a branch, open a GitHub PR, check CodeRabbit review, and wait for user approval before merging
argument-hint: "<branch-name>"
---

# /pr-coderabbit-merge Workflow

1. **Ensure Branch, Implementation & Verification**
   - Confirm you are on a feature branch (not `main`), e.g. `ft-designs` or `ft/<task>`.
   - Implement the requested feature or fix.
   - Run `flutter analyze` and `flutter test` (plus any relevant Antigravity skills such as `dart-run-static-analysis`, `flutter-add-widget-test`, or `code-review`) and verify 0 issues and all tests pass.
   - Commit changes with author `arjunpshaji <arjunpspadiyoor10@gmail.com>`.

2. **Push & Open Pull Request**
   - Push the branch: `git push -u origin <branch>`
   - Create or locate the PR targeting `main`:
     ```bash
     gh pr create --base main --head <branch> --fill
     ```

3. **Wait for & Inspect CodeRabbit Review**
   - Poll PR checks/comments until CodeRabbit finishes its review check:
     ```bash
     gh pr view <PR_NUMBER> --comments
     gh api repos/arjunpshaji/coloringbook/pulls/<PR_NUMBER>/comments
     ```
   - **Fallback for skipped/excluded PRs:** If all changed files are excluded by `.coderabbit.yaml` `path_filters` and CodeRabbit completes with no reviewable files, record that status and proceed to Step 4.
   - Fix any valid findings on the feature branch, re-run `flutter analyze && flutter test`, and push updates to re-trigger CodeRabbit.

4. **Request User Merge Approval via Slack / Chat (Mandatory Gate)**
   - Do **not** run `gh pr merge` without explicit user approval.
   - Send the PR link, CodeRabbit review summary/status, and test results to `#all-coloring-book-app` (`C0CRWG0H1HA`) via `scripts/slack_bridge/notify.mjs` (or Zapier `slack_send_channel_message` when explicitly approved) and in chat, then wait for confirmation before running `gh pr merge <PR_NUMBER> --merge`.
