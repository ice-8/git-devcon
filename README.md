# git-devcon

Run a coding agent (Claude Code) in a devcontainer on a **clone** of your repo, and exchange work
with it through **bundle files** — the host never runs git inside anything the agent can write.

Why: any host-side `git` command in an agent-writable repo executes its `.git/config` and
`.git/hooks` (core.fsmonitor, pager, hooksPath, aliases, ...). See CVE-2026-26268 (Cursor) and
"Devcontainer Git Hooks Security" (milanjovanovic.tech). A read-only mount over `.git/hooks` does
not help: the agent can rename `.git` and recreate it (verified experimentally).

## Flow
    cd ~/scripts/myproj
    git-devcon init      # once: clone (no remotes, branch agent/work) into ~/.git-devcon/projects/myproj,
                          # and .devcon/ (container config) in YOUR repo: review it, commit it
    git-devcon run       # publish main, start this project's container, check its firewall, `devcon pull`, agent
    # agent commits, runs `devcon push`
    git-devcon in        # bundle -> verify -> quarantine repo -> strict fsck -> risk scan, then the
                          # changes land in your working tree UNCOMMITTED (BLOCK findings: nothing is
                          # applied until `in --accept-risky`). Review in git status / your IDE, then
                          # `git commit --no-edit` or `git merge --abort`
    git-devcon review    # optional: commits, stat, risk scan, container config diff, full diff
    git-devcon out       # publish new main for the agent
    git-devcon down      # stop this project's container (`down --rm`: also remove it)

Other commands: `shell` (bash in this project's container), `info` (paths, images, container,
how to enter/stop), `update-devcontainer` (re-fetch the reference, rebuild the base image),
`selftest`. `run`, `shell`, `info`, `down` act on the project of the current directory.

Settings (environment variables): DEVCON_HOME, DEVCON_BASE, DEVCON_BRANCH, DEVCON_AGENT_CMD,
DEVCON_DC_REPO, DEVCON_DC_TAG, DEVCON_MAX_BUNDLE_MB, DEVCON_LOGIN.

### How it works
Only bundle files cross between your repo and the agent's clone.

```mermaid
sequenceDiagram
    actor You
    participant H as git-devcon (host)
    participant B as inbox / outbox (bundle files)
    participant C as Container (agent's clone)

    Note over You,C: init, once per project
    You->>H: git-devcon init
    H->>H: clone without remotes, branch agent/work
    H->>You: .devcon/ in your repo
    H->>B: inbox: main
    You->>You: review and commit .devcon/

    Note over You,C: run
    You->>H: git-devcon run
    H->>H: check .devcon/ (committed, firewall command present)
    H->>B: inbox: main
    H->>H: build the base image if missing
    H->>C: devcontainer up
    opt container was not running
        C->>C: postStartCommand: init-firewall.sh, then devcon-firewall if configured
    end
    H->>C: check the firewall (rules, api.anthropic.com yes, example.com no)
    alt up or check failed
        H->>C: stop the container
        H-->>You: error, agent not started
    else firewall works
        H->>C: devcon pull
        B->>C: main, merged into agent/work
        H->>C: start the agent
        C->>C: agent edits and commits
        C->>B: devcon push, outbox: agent/work
    end

    Note over You,C: in
    You->>H: git-devcon in
    B->>H: agent/work
    H->>H: verify, quarantine repo, strict fsck, risk scan
    alt bundle rejected or BLOCK findings
        H-->>You: nothing applied (after review: in --accept-risky for findings)
    else clean or accepted
        H->>You: changes in your working tree, uncommitted
        You->>You: git commit --no-edit, or git merge --abort
    end

    Note over You,C: next round
    You->>H: git-devcon out
    H->>B: inbox: new main
    C->>C: devcon pull, continue
```

### Container lifecycle
```mermaid
stateDiagram-v2
    state "No container" as None
    state "Starting: postStartCommand sets up the firewall" as Starting
    state "Firewall check" as Check
    state "Running: agent or shell" as Running
    state "Running, firewall lost" as Open
    state "Stopped" as Stopped

    [*] --> None
    None --> Starting: run (builds images, creates)
    Stopped --> Starting: run (same container)
    Starting --> Check: up succeeded
    Starting --> Stopped: up failed
    Check --> Running: passed
    Check --> Stopped: failed
    Running --> Check: run again (no postStartCommand)
    Running --> Stopped: down
    Running --> Open: docker restart (no postStartCommand)
    Open --> Check: run
    Running --> None: down --rm
    Stopped --> None: down --rm
```

- The container keeps running after the agent exits; only `down` or a failed `run` stops it.
- `shell` does not start or stop anything: with the firewall lost it warns and still lets you in.
- After a change (committed) in `.devcon/allowlist.txt`: `down`, then `run`. In `.devcon/Dockerfile` or
  `devcontainer.json`, or after a git-devcon update: `down --rm`, then `run`, because an existing
  container is reused as it was created.
- `down --rm` keeps the volumes (Claude login, shell history) and the agent's clone.

## Containers
- **One container per project**, labelled `devcon.project=<name>` and `devcon.home=<DEVCON_HOME>`.
  It sees only its own clone (`/workspace/<name>`), its inbox (read-only), its outbox and its config.
- **Base image** `git-devcon-base:<version>-<DEVCON_DC_TAG>`, built once and shared by all projects:
  Anthropic's reference `.devcontainer` (vendored at the pinned tag into `~/.git-devcon/devcontainer`,
  unmodified) built as `git-devcon-ref:<tag>`, plus one overlay layer from `~/.git-devcon/overlay`:
  `/usr/local/bin/devcon-firewall` and a sudoers line that allows exactly that script, with no arguments.
- **Project config** `.devcon/` in your repo (not `.devcontainer/`, which may be the project's own and
  which VS Code would offer for "Reopen in Container", bypassing `run`):
  - `allowlist.txt`: extra domains for this project, one host name per line;
  - `Dockerfile`: `FROM ${DEVCON_BASE_IMAGE}`, add project packages here;
  - `devcontainer.json`: no absolute host paths; `run` passes them as `${localEnv:DEVCON_*}`.

  `run` reads it only from your repo, never from the agent's clone, and refuses while `.devcon/` has
  uncommitted changes, so an agent edit counts only after you accepted it with `in` and committed it.
- **Firewall**: Anthropic's reference firewall plus an optional project allowlist; git-devcon only
  checks it before starting the agent. `postStartCommand` is the reference
  `sudo /usr/local/bin/init-firewall.sh`; when `~/.git-devcon/firewall/allowlist.txt` (all projects)
  or `.devcon/allowlist.txt` (both mounted read-only) has entries, it is followed by
  `&& sudo /usr/local/bin/devcon-firewall`, which only adds the domains' IPs to the reference ipset
  (`ipset add -exist`, no iptables). `init` writes the matching command; `run` refuses a config whose
  `postStartCommand` lacks the reference script, or lacks the step while an allowlist has entries.
  Allowlists apply when the container starts: after a change, `down`, then `run`. Before the agent
  starts, `run` checks: OUTPUT policy DROP, ESTABLISHED and `allowed-domains` rules present,
  api.anthropic.com reachable, example.com not (3-8 s timeouts). If anything fails (or
  `postStartCommand` fails) the agent is not started, the container is stopped and the error says
  what is wrong; recreate it with `down --rm` + `run`. `shell` runs the same check and warns.
- **Claude login**: `DEVCON_LOGIN=project` (default) keeps a volume per project
  (`git-devcon-claude-<name>`, one `/login` per project); `shared` uses one volume `git-devcon-claude`
  for all. The default is per project because `~/.claude` holds settings, hooks and plugins that run,
  and transcripts: a shared volume lets one project's agent plant code that runs in another's container.
- The devcontainer CLI's `--workspace-folder` is an empty host dir (`~/.git-devcon/containers/<name>`),
  with `--mount-workspace-git-root=false`: the CLI runs `git rev-parse` in that folder, so it must not
  be the clone.
- VS Code: Dev Containers: Attach to Running Container.

## Teardown
To remove everything and start over as a new user (default `DEVCON_HOME`; substitute yours). First make
sure nothing is lost: `~/.git-devcon/projects/<name>` holds the agent's clone with any work not yet
delivered, `~/.git-devcon/outbox` any bundles not yet taken in.

```sh
# containers of all projects (or `git-devcon down --rm` in each project)
docker ps -aq --filter label=devcon.home="$HOME/.git-devcon" | xargs docker rm -f
# volumes: Claude login, shell history
docker volume ls -q | grep '^git-devcon-' | xargs docker volume rm
# images: reference and base
docker images --format '{{.Repository}}:{{.Tag}}' | grep -E '^git-devcon-(ref|base):' | xargs docker rmi
# clones, inbox, outbox, vendored .devcontainer, overlay, global allowlist
rm -rf ~/.git-devcon
```

`.devcon/` stays committed in your repo; for a first run from `init`, `git rm -r .devcon` and commit.

## Threat model
| Vector | Handling |
|---|---|
| Hooks/config in the agent clone | host never runs git there; the devcontainer CLI is not pointed at it either |
| Malicious tree (`.git` entry) in a bundle | quarantine bare repo + `fsckObjects` (plain bundle fetch does not fsck in git 2.43) |
| Garbage/huge/symlinked bundle | `bundle verify`, size cap, symlink refused |
| Unreachable secrets copied into clone | `clone --no-local` copies reachable objects only |
| Malicious content merged into main (.vscode, .devcontainer, .devcon, .claude, .mcp.json, .lfsconfig, CI, Makefile, symlinks, submodules, terraform local-exec ...) | risk scan (NUL-separated paths, so quoting tricks do not hide a file), gate in `in` |
| Files that run by themselves once on disk (IDE settings/tasks, linter/test configs like eslint.config.js, conftest.py) | the gate runs BEFORE `in` writes files: BLOCK for .vscode/.claude, linter/test configs etc. Everything else you run yourself is covered by your review |
| Agent changes its container config (.devcon/, .devcontainer/) | BLOCK, plus a separate diff of these files with lines marked `!!` (lifecycle commands incl. initializeCommand, mounts/workspaceMount, runArgs: --privileged, --network=host, --cap-add, docker.sock, sudoers, curl\|sh); `run` uses only your committed copy |
| Agent widens its own network access | allowlists are read-only mounts from your side; the sudoers line allows the firewall script without arguments |
| Firewall setup fails or is missing (e.g. after `docker restart`) | `run` checks the result before every agent start: agent not started, container stopped |
| One project's agent reaches another project | separate containers, clones, inbox/outbox; login volume per project by default |
| Agent pre-plants symlinks in the inbox | inbox is mounted read-only; host writes bundles in `meta/` (not mounted) and renames them into the inbox |
| Agent exfiltrates over network | the reference egress firewall plus your allowlists; the outbox is writable by design |

## Limitations
- `run` with per-project containers is untested with a real Docker: `selftest` drives it through
  docker/devcontainer stubs. The earlier single-container layout was seen working on macOS + Lima
  (virtiofs, uid 1000). Linux hosts with uid != 1000 are untested.
- `selftest`: 119 checks (git logic incl. hostile clone and bundles, allowlist script with stubbed
  iptables/ipset/dig, `.devcon/` generation, risk scan, run/shell/down arguments and the firewall check
  against stubbed states). No docker needed; the reference `init-firewall.sh` itself is not exercised.
- The firewall allows the IPs resolved when the container starts (as the reference does): a domain
  whose IPs change needs `down` + `run`.
- How fast a broken reference firewall fails is up to `init-firewall.sh`: its `curl` to
  api.github.com/meta has no timeout of its own.
- Risk scan is a heuristic, not a substitute for reading the diff.
- Bash 3.2 compatible; needs git, and docker + devcontainer CLI for `run`, `shell`, `down`.
