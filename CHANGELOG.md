# Changelog

What changed for the user, newest last.

## v0.2
- devcontainer = Anthropic's reference `.devcontainer` (Dockerfile + egress firewall) vendored at a pinned tag (`DEVCON_DC_TAG`), unmodified. git-devcon adds mounts/env via `devcontainer up --mount/--remote-env` (untested with a real Docker).
- `git-devcon info` shows paths, devcontainer version and how to enter; printed after `init`.
- Works as `git-devcon` or `git devcon`.

## v0.3
- `merge` leaves the agent's changes in your working tree uncommitted (review in `git status` / IDE,
  then `git commit --no-edit` or `git merge --abort`); the risk gate runs before any file is written.
- `in` prints the risk scan; `review` also shows the full diff; `shell` = bash in /workspace.
- Risk scan: NUL-separated paths; BLOCK adds .claude/, .mcp.json, .lfsconfig, linter/test configs
  (*.config.{js,cjs,mjs,ts}, .eslintrc.{js,cjs}, conftest.py, setup.py).
- `out` writes the bundle outside the agent-writable inbox and renames it in.

## v0.4
- `merge` is folded into `in`: one command fetches, checks, scans and puts the changes in your working
  tree uncommitted. BLOCK findings stop it before any file is written (`in --accept-risky`).
- `in` refuses to apply over an unfinished merge, a dirty tree or another branch, and says what to do;
  the bundle is still fetched into `devcon/agent/work` for `review`.

## v0.5
- Renamed from git-airlock: command `git devcon` / `git-devcon`, in-container helper `devcon pull|push`,
  env `DEVCON_*`, home `~/.git-devcon`, mounts `/devcon/in` and `/devcon/out`, ref `devcon/agent/work`.
- Migrating: install the new script, run `git devcon init` in each project (fresh agent clone under
  `~/.git-devcon`), recreate the container with `git devcon run`; then delete `~/.git-airlock` and the
  old `git-airlock` binary.
