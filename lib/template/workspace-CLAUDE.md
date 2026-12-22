# git-devcon workspace
Your project is an isolated clone in /workspace/<name>, with no remotes.
- Work only on branch `@BRANCH@`.
- Start with `devcon pull` (merges the human's latest `@BASE@`). Commit normally. Deliver with `devcon push`. There is no git push.
- Never create, edit, move or recreate anything under `.git/`.
- Changes to .devcontainer, .vscode, .github, CI, Makefiles, scripts or anything that executes code: list them explicitly in your final summary.
- Never commit secrets.
