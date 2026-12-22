# Design

How git-devcon sets up containers and what each defence is for. The README has the short version.

## Containers
- **One container per project**, labelled `devcon.project=<name>` and `devcon.home=<DEVCON_HOME>`.
  It sees only its own clone (`/workspace/<name>`), its inbox (read-only), its outbox and its config.
- **Base image** `git-devcon-base:<version>-<DEVCON_DC_TAG>`, built once and shared by all projects:
  Anthropic's reference `.devcontainer` (vendored at the pinned tag into `~/.git-devcon/devcontainer`,
  unmodified) built as `git-devcon-ref:<tag>`, plus one overlay layer from `lib/overlay/`:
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

## Threat model in detail
| Vector | Handling |
|---|---|
| Hooks/config in the agent clone | host never runs git there; the devcontainer CLI is not pointed at it either |
| Malicious tree (`.git` entry) in a bundle | quarantine bare repo + `fsckObjects` (plain bundle fetch does not fsck in git 2.43) |
| Garbage/huge/symlinked bundle | `bundle verify`, size cap, symlink refused |
| Unreachable secrets copied into clone | `clone --no-local` copies reachable objects only |
| Malicious content merged into your branch (.vscode, .devcontainer, .devcon, .claude, .mcp.json, .lfsconfig, CI, Makefile, symlinks, submodules, terraform local-exec ...) | risk scan (NUL-separated paths, so quoting tricks do not hide a file), gate in `in` |
| Files that run by themselves once on disk (IDE settings/tasks, linter/test configs like eslint.config.js, conftest.py) | the gate runs BEFORE `in` writes files: BLOCK for .vscode/.claude, linter/test configs etc. Everything else you run yourself is covered by your review |
| Agent changes its container config (.devcon/, .devcontainer/) | BLOCK, plus a separate diff of these files with lines marked `!!` (lifecycle commands incl. initializeCommand, mounts/workspaceMount, runArgs: --privileged, --network=host, --cap-add, docker.sock, sudoers, curl\|sh); `run` uses only your committed copy |
| Agent widens its own network access | allowlists are read-only mounts from your side; the sudoers line allows the firewall script without arguments |
| Firewall setup fails or is missing (e.g. after `docker restart`) | `run` checks the result before every agent start: agent not started, container stopped |
| One project's agent reaches another project | separate containers, clones, inbox/outbox; login volume per project by default |
| Agent pre-plants symlinks in the inbox | inbox is mounted read-only; host writes bundles in `meta/` (not mounted) and renames them into the inbox |
| Agent exfiltrates over network | the reference egress firewall plus your allowlists; the outbox is writable by design |

