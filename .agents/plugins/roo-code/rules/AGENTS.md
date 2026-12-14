# Roo Code Custom Modes Reference

Adapted from the official `RooCodeInc/Roo-Code` repository (`roomodes.yaml` in this plugin).

- **Note:** Roo Code itself is a VS Code extension (`RooCodeInc/Roo-Code`), not a native Antigravity plugin. This plugin packages Roo Code's reusable project skills (`roo-conflict-resolution`, `roo-commit`, `roo-resolve-conflicts`) and `.roomodes` definitions for use in this repository.
- Available custom mode personas defined in `roomodes.yaml`:
  - `translate`: Maintain and update localization/translation files accurately.
  - `issue-fixer`: Analyze GitHub issues, implement fixes with tests, and prepare PRs via `gh`.
  - `pr-fixer`: Address PR review comments, diagnose CI/test failures, and resolve merge conflicts.
  - `merge-resolver`: Analyze git blame and commit history to resolve PR merge conflicts.
