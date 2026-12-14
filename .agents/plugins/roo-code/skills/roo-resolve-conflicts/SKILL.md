---
name: roo-resolve-conflicts
description: "Resolve merge conflicts for a pull request intelligently using git history and commit context. Adapted from RooCodeInc/Roo-Code (.roo/commands/roo-resolve-conflicts.md)."
---

# Resolve Merge Conflicts (Roo Code Workflow)

Resolve merge conflicts for a specific pull request by analyzing git history, commit messages, and code changes to make intelligent resolution decisions.

## Workflow Steps

1. **Initialize PR Resolution**
   ```bash
   gh pr view [PR_NUMBER] --json title,body,headRefName,baseRefName
   gh pr checkout [PR_NUMBER] --force
   git fetch origin main
   GIT_EDITOR=true git rebase origin/main
   ```

2. **Identify Conflicts**
   ```bash
   git status --porcelain | grep "^UU"
   ```

3. **Analyze Each Conflict**
   - Read the conflict markers in each conflicted file.
   - Run `git blame` on conflicting sections and inspect commit messages for context.
   - Determine the intent behind each change.

4. **Apply Resolution Strategy**
   - Bugfixes generally take precedence over features.
   - Recent changes or security fixes take precedence when appropriate.
   - Combine non-conflicting changes and preserve test updates alongside code changes.
   - Verify no syntax errors or remaining conflict markers after resolution.

5. **Complete Resolution**
   ```bash
   git add [resolved-files]
   GIT_EDITOR=true git rebase --continue
   ```
