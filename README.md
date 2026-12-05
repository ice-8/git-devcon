# git-airlock

Run a coding agent (Claude Code) in a devcontainer on a **clone** of your repo, and exchange work
with it through **bundle files** — the host never runs git inside anything the agent can write.

Why: any host-side `git` command in an agent-writable repo executes its `.git/config` and
`.git/hooks` (core.fsmonitor, pager, hooksPath, aliases, ...). See CVE-2026-26268 (Cursor) and
"Devcontainer Git Hooks Security" (milanjovanovic.tech). A read-only mount over `.git/hooks` does
not help: the agent can rename `.git` and recreate it (verified experimentally).

## Flow
    cd ~/scripts/myproj
    git-airlock init      # once: clone (no remotes, branch agent/work) into ~/.git-airlock/projects/myproj
    git-airlock run       # publish main, start container, `airlock pull`, start agent
    # agent commits, runs `airlock push`
    git-airlock in        # bundle -> verify -> quarantine repo -> strict fsck -> refs/remotes/airlock/agent/work
    git-airlock review    # commits, stat, risk scan
    git-airlock merge     # refuses on BLOCK findings; --accept-risky after reading the diff
    git-airlock out       # publish new main for the agent

One container, workspace = `~/.git-airlock/projects`, one clone per project. Settings:
AIRLOCK_HOME, AIRLOCK_BASE, AIRLOCK_BRANCH, AIRLOCK_IMAGE, AIRLOCK_AGENT_CMD, AIRLOCK_TRACE
(env or `~/.config/git-airlock/config`).

## Threat model
| Vector | Handling |
|---|---|
| Hooks/config in the agent clone | host never runs git there (`doctor` only parses config read-only) |
| Malicious tree (`.git` entry) in a bundle | quarantine bare repo + `fsckObjects` (plain bundle fetch does not fsck in git 2.43) |
| Garbage/huge bundle | `bundle verify`, size cap |
| Unreachable secrets copied into clone | `clone --no-local` copies reachable objects only |
| Malicious content merged into main (.vscode, .devcontainer, CI, Makefile, symlinks, submodules, terraform local-exec ...) | risk scan, merge gate |
| Agent exfiltrates over network / abuses mounts | NOT handled: container network is open; inbox is ro, outbox rw |

## Limitations
- Docker/devcontainer parts (`run`, generated devcontainer.json, Claude volume ownership) are **untested**; `selftest` covers only git logic (39 checks incl. hostile clone and bundles).
- Risk scan is a heuristic, not a substitute for reading the diff.
- Bash 3.2 compatible; needs git, and docker + devcontainer CLI for `run`.

## v0.2
- devcontainer = Anthropic's reference `.devcontainer` (Dockerfile + egress firewall) vendored at a pinned tag (`AIRLOCK_DC_TAG`), unmodified. git-airlock adds mounts/env via `devcontainer up --mount/--remote-env` (untested with a real Docker).
- `git-airlock info` shows paths, devcontainer version and how to enter; printed after `init`.
- Works as `git-airlock` or `git airlock`.
