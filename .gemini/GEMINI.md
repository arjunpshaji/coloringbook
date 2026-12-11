# GSD Methodology — Mission Control Rules

> **Get Shit Done**: A spec-driven, context-engineered development methodology.
> 
> These rules enforce disciplined, high-quality autonomous development.

---

## Canonical Rules

**All canonical rules are in [PROJECT_RULES.md](../PROJECT_RULES.md).**

This file provides Gemini-specific integration. For the complete methodology, see PROJECT_RULES.md.

---

## Core Principles

1. **Plan Before You Build** — No code without specification
2. **State Is Sacred** — Every action updates persistent memory
3. **Context Is Limited** — Prevent degradation through hygiene
4. **Verify Empirically** — No "trust me, it works"

---

## Quick Reference

```
Before coding    → Check SPEC.md is FINALIZED
Before file read → Search first, then targeted read
After each task  → Update STATE.md
After 3 failures → State dump + fresh session
Before "Done"    → Empirical proof captured
```

---

## Workflow Integration

These rules integrate with the GSD workflows:

| Workflow | Rules Enforced |
|----------|----------------|
| `/map` | Updates ARCHITECTURE.md, STACK.md |
| `/plan` | Enforces Planning Lock, creates ROADMAP |
| `/execute` | Enforces State Persistence after each task |
| `/verify` | Enforces Empirical Validation |
| `/pause` | Triggers Context Hygiene state dump |
| `/resume` | Loads state from STATE.md |

---

## Gemini-Specific Tips

For Gemini-specific enhancements, see [adapters/GEMINI.md](../adapters/GEMINI.md).

Key recommendations:
- **Flash** for quick iterations and simple edits
- **Pro** for complex planning and analysis
- Large context is available but **search-first** still applies

---

## PR, CodeRabbit & Merge Approval Policy

For any requested code change in this repository, follow this gated loop unless the user explicitly asks to skip PR/review:

1. **Branch & Verify:** Work on a feature branch (e.g. `ft-designs`), commit clean changes as `arjunpshaji <arjunpspadiyoor10@gmail.com>`, and verify with `flutter analyze` and `flutter test`.
2. **Push & Open PR:** Push the feature branch (`git push -u origin <branch>`) and open a pull request targeting `main` via `gh pr create --base main --head <branch> --fill`.
3. **Check CodeRabbit Review:** Wait for CodeRabbit to complete its PR review, then inspect comments with `gh pr view --comments` and `gh api repos/arjunpshaji/coloringbook/pulls/<PR_NUMBER>/comments`. Address any valid bugs/findings, re-run `flutter analyze && flutter test`, and push fixes to the PR branch.
4. **User Approval Gate (MANDATORY):** Never merge a PR autonomously. Present the PR URL, CodeRabbit review summary, and test results to the user and wait for explicit approval before running `gh pr merge`.

---

*GSD Methodology adapted for Google Antigravity*
*Canonical rules: [PROJECT_RULES.md](../PROJECT_RULES.md)*
*Source: https://github.com/glittercowboy/get-shit-done*

