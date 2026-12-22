# git-devcon workspace
Your project is an isolated clone in /workspace/<name>, with no remotes.
- Start with `devcon pull`: it takes the human's current branch X from the inbox, switches you to your branch `agent/X` (made from X the first time) and merges X into it. Run it again when the human says they switched branches; commit first, it refuses with uncommitted changes.
- Work only on `agent/X`. Commit normally. Deliver with `devcon push` (sends the current `agent/X`). There is no git push.
- Never create, edit, move or recreate anything under `.git/`.
- Changes to .devcontainer, .vscode, .github, CI, Makefiles, scripts or anything that executes code: list them explicitly in your final summary.
- Never commit secrets.
