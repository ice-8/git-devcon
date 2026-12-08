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

## v0.6 (breaking)
- One container per project instead of one shared container: labels `devcon.project` / `devcon.home`,
  only the project's own clone, inbox, outbox and config are mounted.
- Shared base image `git-devcon-base:<version>-<DEVCON_DC_TAG>` = unmodified reference image + overlay
  (`devcon-firewall`, sudoers line for it only, no arguments).
- `init` writes `.devcon/` (allowlist.txt, Dockerfile, devcontainer.json) in your repo; `run` uses only
  your committed copy and refuses while it has uncommitted changes.
- Extensible firewall: base and project allowlists (read-only mounts) added to the reference ipset,
  re-applied on every `run`; fail-closed, the agent is not started when it fails.
- `DEVCON_LOGIN=project|shared` (default `project`): Claude login volume per project or shared.
- New command `down [--rm]`; `run`, `shell`, `info` act on the current project.
- Risk scan: `.devcon/` is BLOCK; `in`/`review` print a separate container config diff with dangerous
  lines marked `!!`.
- Layout: bundles in `inbox/<name>/` and `outbox/<name>/`; inbox and helper mounted read-only.
  Containers made by 0.5 are not used: start new ones with `git devcon run`.
- Version history moved from README to this file.
