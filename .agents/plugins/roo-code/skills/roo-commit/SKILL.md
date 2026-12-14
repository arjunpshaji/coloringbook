---
name: roo-commit
description: "Commit and push changes with a descriptive conventional commit message. Adapted from RooCodeInc/Roo-Code (.roo/commands/commit.md)."
---

# Commit Changes (Roo Code Workflow)

1. Analyze the current changes to understand what needs to be committed:

   ```bash
   git status --short
   git diff HEAD
   ```

2. Based on the diff output, formulate a commit message following conventional commit format (`type(scope): brief description`):

   - **feat**: New feature or functionality
   - **fix**: Bug fix
   - **refactor**: Code restructuring without behavior change
   - **docs**: Documentation changes
   - **test**: Adding or updating tests
   - **chore**: Maintenance tasks, dependencies, configs
   - **style**: Formatting, whitespace, no logic changes

3. Stage changes, commit, and handle any pre-commit/pre-push hook failures by fixing lint, typecheck, test, or formatting errors and retrying.

**Tips:**
- Keep the first line under 72 characters.
- Use imperative mood ("add", "fix", "update").
- Split unrelated changes into separate commits when appropriate.
