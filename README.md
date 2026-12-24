# git-devcon

Run a coding agent (Claude Code) in a devcontainer on a **clone** of your repo, and exchange work
with it through **bundle files**. The host never runs git inside anything the agent can write to.

Why: a host-side `git` command in an agent-writable repo can execute code from its `.git/config`
and hooks (core.fsmonitor on `status`, pager on `log`, hooks on `commit`, ...). See [CVE-2026-26268](https://nvd.nist.gov/vuln/detail/CVE-2026-26268) (Cursor) and
["Devcontainer Git Hooks Security"](https://milanjovanovic.tech/blog/devcontainer-git-hooks-escape) (milanjovanovic.tech). A read-only mount over `.git/hooks` does
not help: the agent can rename `.git` and recreate it (verified experimentally).

![git status in the agent's clone runs the agent's code; git devcon in from your repo runs nothing and stages the change](docs/demo.gif)

## Install
Needs bash (3.2 is enough) and git; for the container: docker and the
[devcontainer CLI](https://github.com/devcontainers/cli).

    git clone https://github.com/ice-8/git-devcon && cd git-devcon
    ./install.sh             # copies to ~/.local/share/git-devcon, links ~/.local/bin/git-devcon
    git devcon selftest      # no docker needed

## Quick start
    cd ~/src/myproj
    git devcon init          # once: agent clone + .devcon/ (container config) in your repo
    git add .devcon && git commit -m 'git-devcon config'
    git devcon run           # container, firewall check, agent; the agent ends with `devcon push`
    git devcon in            # checks the agent's commits, stages them (git diff --cached), no commit
    git commit --no-edit     # accept (or: git merge --abort)
    git devcon out           # publish your branch again for the agent

## Branches
The agent works on the branch you are on. For your branch X it has `agent/X` in its clone; `in`
takes `agent/X` into X. A feature branch for a PR:

    git switch -c feature    # from an up-to-date main
    git devcon out           # or run; tell the agent: devcon pull (it switches to agent/feature)
    git devcon in            # on feature: the agent's work for feature, staged
    git commit --no-edit && git push origin feature   # then open the PR as usual

To move the agent to another branch: `git switch other && git devcon out`, and tell it `devcon pull`
(it commits first). Its branches stay in its clone, so you can come back to one later. The outbox holds
one bundle, for the agent's current branch: `out` warns when it holds work for another branch that
`in` has not taken (switch to that branch, then `in`). Your branches `agent` and `agent/*` are refused.

## How it works
- `init` makes the agent's clone in `~/.git-devcon/projects/<name>`: no remotes, branch `agent/<your branch>`.
- `run` starts one container per project from Anthropic's reference devcontainer, with its egress
  firewall, checks the firewall, and starts the agent there. The container sees only its clone.
- Work crosses only as bundle files: `out` puts your current branch X in the inbox, the agent's
  `devcon push` puts `agent/X` in the outbox.
- `in` unpacks the bundle into a throw-away repo with strict fsck, scans the diff for risky files and
  stops on findings, then merges without committing: the changes are staged, see them with `git diff --cached`.

Diagrams of the whole cycle and the container lifecycle: [docs/diagrams.md](docs/diagrams.md).
Container setup and the full threat table: [docs/design.md](docs/design.md).

## Commands
| Command | What it does |
|---|---|
| `init` | once per project: agent clone, `.devcon/` in your repo, publish your branch, print `info` |
| `run` | publish your branch, start this project's container, check the firewall, `devcon pull`, start the agent |
| `shell` | bash inside this project's container |
| `down [--rm]` | stop this project's container (`--rm`: also remove it; volumes are kept) |
| `in [--accept-risky]` | take the agent's bundle and stage its changes without committing (`git diff --cached`) |
| `review [path...]` | commits, stat, risk scan, container config diff, full diff of the last bundle; with paths: only their diff |
| `out` | publish your current branch for the agent (after you commit) |
| `info` | paths, images, this project's container, how to enter or stop it, pending bundles |
| `update-devcontainer` | re-fetch the reference devcontainer, rebuild the base image |
| `selftest` | hostile clone, hostile bundles, firewall and config tests (no docker needed) |

`run`, `shell`, `down`, `in`, `review`, `out` act on the git repo of the current directory.
Inside the container the agent has `devcon pull` and `devcon push`.

## Configuration
| Variable | Default | |
|---|---|---|
| `DEVCON_HOME` | `~/.git-devcon` | clones, inbox, outbox, vendored devcontainer |
| `DEVCON_AGENT_CMD` | `claude` | what `run` starts in the container |
| `DEVCON_DC_REPO` | `https://github.com/anthropics/claude-code` | where the reference devcontainer comes from |
| `DEVCON_DC_TAG` | pinned tag | its tag |
| `DEVCON_MAX_BUNDLE_MB` | `200` | `in` refuses bigger bundles |
| `DEVCON_LOGIN` | `project` | Claude login volume per project, or `shared` for one volume for all |

Per project, in `.devcon/` (committed; `run` refuses uncommitted changes): `allowlist.txt` (extra
domains), `Dockerfile` (project packages), `devcontainer.json`. All projects: `~/.git-devcon/firewall/allowlist.txt`.
The agent is told to ask for a missing domain or package by changing `.devcon/` in its clone: it reaches
you as a blocking finding of `in`; after `in --accept-risky` and a commit, `down --rm` + `run` applies it.

## Threat model
Assumes the agent may be hostile: prompt-injected, or simply wrong.

Protects against:
- code from the agent's repo running on your host through git (hooks, `.git/config`), because the
  host never runs git in the clone;
- malformed or malicious bundles (a `.git` entry in a tree, garbage, symlinks, huge files);
- risky changes reaching your disk unnoticed: IDE tasks, CI, devcontainer config, linter/test configs,
  symlinks, submodules are blocked until you accept them;
- the agent widening its own container: `run` uses only your committed `.devcon/`, allowlists are
  read-only, sudo allows only the firewall scripts;
- network access beyond the allowlist, and one project's agent reaching another project.

Does not protect against:
- code you run yourself after accepting it (tests, builds, `npm install`): read the diff first;
  the risk scan is a heuristic;
- exfiltration to allowed domains (GitHub, npm, api.anthropic.com, your allowlist);
- container escapes through docker or kernel bugs;
- anything you put in the container yourself: secrets, mounts, the Claude login.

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
# images: one per project, built by the devcontainer CLI as vsc-<name>-<hash>
ls ~/.git-devcon/containers | tr A-Z a-z | while read -r n; do
  docker images --format '{{.Repository}}' | grep -E "^vsc-$n-[0-9a-f]+(-uid)?$"
done | xargs docker rmi
# clones, inbox, outbox, vendored .devcontainer, global allowlist
rm -rf ~/.git-devcon
# the tool itself (install.sh)
rm -rf ~/.local/bin/git-devcon ~/.local/share/git-devcon
```

If `~/.git-devcon` is already gone, find the per-project images with `docker images | grep '^vsc-'`
and remove those named after your projects (VS Code Dev Containers uses the same `vsc-` prefix).

`.devcon/` stays committed in your repo; for a first run from `init`, `git rm -r .devcon` and commit.

## Repository layout
| Path | |
|---|---|
| `git-devcon` | the host-side command |
| `lib/devcon` | `devcon pull` / `devcon push`, mounted into the container |
| `lib/overlay/` | image layer on top of the reference image: allowlist script, sudoers line |
| `lib/template/` | files `init` writes: `.devcon/`, the agent's workspace notes, the global allowlist |
| `test/selftest.sh` | `git-devcon selftest` |
| `docs/` | diagrams, design, demo recording script (`demo.tape`) and its output (`demo.gif`, `demo.mp4`) |
| `.devcon/` | this repo's own git-devcon config: git-devcon is developed with git-devcon (not used by the tool) |
| `.github/workflows/ci.yml` | shellcheck, and `selftest` on Linux and on macOS with the stock bash 3.2 |

## Limitations
- End to end (per-project container, firewall check, agent, `in`/`out`): tested on macOS + Colima
  (Lima, virtiofs, uid 1000). Linux hosts are untested end to end; with uid != 1000 the agent likely
  cannot write its clone.
- CI runs `shellcheck` and `selftest` on Linux and macOS (stock bash 3.2); no container there.
- `selftest`: 142 checks (git logic incl. hostile clone and bundles, allowlist script with stubbed
  iptables/ipset/dig, `.devcon/` generation, risk scan, run/shell/down arguments and the firewall check
  against stubbed states). No docker needed; the reference `init-firewall.sh` itself is not exercised.
- The firewall allows the IPs resolved when the container starts (as the reference does): a domain
  whose IPs change needs `down` + `run`.
- How fast a broken reference firewall fails is up to `init-firewall.sh`: its `curl` to
  api.github.com/meta has no timeout of its own.
- Risk scan is a heuristic, not a substitute for reading the diff.

## Security
Report vulnerabilities privately, see [SECURITY.md](SECURITY.md).

## License
MIT, see [LICENSE](LICENSE).
