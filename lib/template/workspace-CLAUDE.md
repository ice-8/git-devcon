# git-devcon workspace
Your project is an isolated clone in /workspace/<name>, with no remotes.
- Start with `devcon pull`: it takes the human's current branch X from the inbox, switches you to your branch `agent/X` (made from X the first time) and merges X into it. Run it again when the human says they switched branches; commit first, it refuses with uncommitted changes.
- Work only on `agent/X`. Commit normally. Deliver with `devcon push` (sends the current `agent/X`). There is no git push.
- A domain blocked by the firewall or a tool not installed: do not work around it. Add the domain to `.devcon/allowlist.txt` or the package to `.devcon/Dockerfile`, commit, `devcon push`, and tell the human it works after they accept it (`git-devcon in --accept-risky`), commit and recreate the container (`git-devcon down --rm && git-devcon run`).
- Never create, edit, move or recreate anything under `.git/`.
- Changes to .devcontainer, .vscode, .github, CI, Makefiles, scripts or anything that executes code: list them explicitly in your final summary.
- Never commit secrets.
