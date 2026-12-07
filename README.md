# git-devcon

Run a coding agent (Claude Code) in a devcontainer on a **clone** of your repo, and exchange work
with it through **bundle files** — the host never runs git inside anything the agent can write.

Why: any host-side `git` command in an agent-writable repo executes its `.git/config` and
`.git/hooks` (core.fsmonitor, pager, hooksPath, aliases, ...). See CVE-2026-26268 (Cursor) and
"Devcontainer Git Hooks Security" (milanjovanovic.tech). A read-only mount over `.git/hooks` does
not help: the agent can rename `.git` and recreate it (verified experimentally).

## Flow
    cd ~/scripts/myproj
    git-devcon init      # once: clone (no remotes, branch agent/work) into ~/.git-devcon/projects/myproj
    git-devcon run       # publish main, start container, `devcon pull`, start agent
    # agent commits, runs `devcon push`
    git-devcon in        # bundle -> verify -> quarantine repo -> strict fsck -> risk scan, then the
                          # changes land in your working tree UNCOMMITTED (BLOCK findings: nothing is
                          # applied until `in --accept-risky`). Review in git status / your IDE, then
                          # `git commit --no-edit` or `git merge --abort`
    git-devcon review    # optional: commits, stat, risk scan, full diff in the terminal
    git-devcon out       # publish new main for the agent

One container, workspace = `~/.git-devcon/projects`, one clone per project. Settings:
DEVCON_HOME, DEVCON_BASE, DEVCON_BRANCH, DEVCON_AGENT_CMD, DEVCON_DC_REPO, DEVCON_DC_TAG,
DEVCON_MAX_BUNDLE_MB (environment variables).

## Threat model
| Vector | Handling |
|---|---|
| Hooks/config in the agent clone | host never runs git there |
| Malicious tree (`.git` entry) in a bundle | quarantine bare repo + `fsckObjects` (plain bundle fetch does not fsck in git 2.43) |
| Garbage/huge bundle | `bundle verify`, size cap |
| Unreachable secrets copied into clone | `clone --no-local` copies reachable objects only |
| Malicious content merged into main (.vscode, .devcontainer, .claude, .mcp.json, .lfsconfig, CI, Makefile, symlinks, submodules, terraform local-exec ...) | risk scan (NUL-separated paths, so quoting tricks do not hide a file), gate in `in` |
| Files that run by themselves once on disk (IDE settings/tasks, linter/test configs like eslint.config.js, conftest.py) | the gate runs BEFORE `in` writes files: BLOCK for .vscode/.claude, linter/test configs etc. Everything else you run yourself is covered by your review |
| Agent pre-plants symlinks in the inbox | host writes bundles in `meta/` (not mounted) and renames them into the inbox |
| Agent exfiltrates over network | partly: the reference devcontainer's egress firewall; inbox, outbox and the helper are mounted rw (`devcontainer up --mount` has no readonly option we rely on) |

## Limitations
- `run` was seen working on macOS + Lima (virtiofs; uid 1000 in the container, mounts, env, egress firewall, `devcon pull`). Linux hosts with uid != 1000 are untested; `selftest` covers only git logic (45 checks incl. hostile clone and bundles).
- Risk scan is a heuristic, not a substitute for reading the diff.
- Bash 3.2 compatible; needs git, and docker + devcontainer CLI for `run`.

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
