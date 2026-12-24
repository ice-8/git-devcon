# Changelog

What changed for the user, newest first.

## v0.11
- The agent's workspace notes: when the firewall blocks a domain or a tool is missing, the agent
  adds it to `.devcon/allowlist.txt` / `.devcon/Dockerfile` in its clone and delivers that with
  `devcon push` instead of only reporting it. You get it as a blocking finding of `in`; accept with
  `in --accept-risky`, commit, then `git-devcon down --rm && git-devcon run`.
- `review <path>...` shows only the diff of those files (paths as in `git diff`, relative to the
  current directory); `review` alone is unchanged.

## v0.10.1
- README: the demo GIF under the intro.

## v0.10
- `in` prints less: the commits, one stat, `risk scan: N blocking` (then the findings), and
  "staged, not committed" with the accept and reject commands on two lines. Gone: the `== risk scan` /
  `== N blocking` lines, the second stat and git's "Automatic merge went well" (conflicts still show).
  On a terminal the count is green at 0, red otherwise, and BLOCK lines are red; no colour when piped.
  `review` is unchanged.
- README, Limitations: the end-to-end test (macOS + Colima) no longer names a version; it says what CI
  covers (`shellcheck`, `selftest` on Linux and macOS, no container) and that Linux hosts are untested end to end.
- docs/demo.tape: a new ~25 s demo, "attack, then defence", one attack: the agent's clone has
  `core.fsmonitor` pointing at a script in its `.git/`; `git status` there runs it, `git devcon in` and
  `git status` in your repo run nothing and stage the change. Ends on a two-line summary with the repo
  URL (also a cover image). No docker or network needed; zsh with a coloured prompt; records
  docs/demo.gif and docs/demo.mp4.

## v0.9.1
- Fixed: after `./install.sh` or a second `run` with the container still there, `devcon` inside the
  container failed with "no such file or directory" (seen on macOS + Colima). The helper was replaced
  with a new file, and the container's single-file mount kept pointing at the deleted one; it is now
  rewritten in place. To repair a container that already has the problem: `git-devcon down --rm && git-devcon run`.

## v0.9
- The agent follows your current branch: `out` (and `run`, `init`) publish the branch you are on, X;
  `devcon pull` switches the agent to `agent/X` (made from X the first time) and merges X; `devcon push`
  sends `agent/X`; `in` and `review` take `agent/X` into X. A feature-branch + PR flow works, and the
  agent keeps one branch per branch of yours. See "Branches" in the README.
- `out` warns when the outbox holds the agent's work for another branch that `in` has not taken.
- **Breaking:** `DEVCON_BASE` and `DEVCON_BRANCH` are gone. The agent's branch for `main` is
  `agent/main` (was `agent/work`); in an existing clone `devcon pull` switches to it and leaves
  `agent/work` as it is. `out`, `in`, `review`, `run` refuse a detached HEAD and your branches `agent`
  or `agent/*`. Branch names: letters, digits, `. _ / + -`.
- **Breaking:** the agent's workspace notes (`~/.git-devcon/projects/CLAUDE.md`) are rewritten on
  every `init` and `run` (they describe the branch flow); edits there are not kept.

## v0.8.3
- README: Limitations say where `run` was tested for real (macOS + Colima, v0.8.3); the "Why" paragraph states the risk precisely (which git commands run which code).
- README and SECURITY.md: the repository URL (https://github.com/ice-8/git-devcon) for cloning and private vulnerability reports.

## v0.8.2
- Fixed `selftest` on macOS: it compared paths through the /var -> /private/var symlink (4 false failures).
- Fixed shellcheck findings (CI was red): selftest body in a function, `info` lists clones without `ls | grep`, install.sh guards its `rm -rf`.

## v0.8.1
- MIT license.
- CI: shellcheck, and `selftest` on Linux and macOS (stock bash 3.2).
- `in` says that the agent's changes are staged (`git diff --cached`, not `git diff`) and prints their stat.
- SECURITY.md: report vulnerabilities through GitHub private vulnerability reporting.
- README: the repo's own `.devcon/` explained; links for the CVE and the article.

## v0.8 (breaking: reinstall)
- The script no longer carries other files inside it: the agent's `devcon`, the image overlay
  (Dockerfile, `devcon-firewall`), the `.devcon/` templates and the selftest are files in `lib/` and
  `test/`. What `init` writes is unchanged.
- **Breaking**: `git-devcon` needs `lib/` next to it. Run `./install.sh` again: it now copies the tree to
  `~/.local/share/git-devcon` and links `~/.local/bin/git-devcon` (argument: a prefix, default `~/.local`).
- The base image is now `git-devcon-base:0.8.0-<tag>` (rebuilt on the next `run`); recreate running
  containers with `down --rm`, then `run`. `~/.git-devcon/overlay` is no longer used and can be deleted.
- Removed the `merge` stub (an error message pointing to `in` since 0.4).
- README rewritten: install, quick start, short how it works and threat model, command and settings
  tables, layout. Diagrams moved to docs/diagrams.md, container details and the full threat table
  to docs/design.md. docs/demo.tape records a demo GIF with VHS.

## v0.7.2
- README: Teardown section (remove containers, volumes, images and `~/.git-devcon` to start over).

## v0.7.1
- README: sequence diagram of the whole cycle (`init`, `run`, `devcon push`, `in`, `out`) and state diagram of the container lifecycle.
- This file is now newest first.

## v0.7 (breaking)
- Fixed: `run` started the reference `init-firewall.sh` twice (postStartCommand via `devcon-firewall`, then
  again from `run`); the second pass flushed the rules under DROP policies, timed out fetching GitHub ranges
  and locked the network down, while `run` sat silent (its output went to a log file).
- The firewall is Anthropic's reference one, run once by `postStartCommand`
  (`sudo /usr/local/bin/init-firewall.sh`); git-devcon no longer runs it nor touches iptables.
  **Breaking**: a `.devcon/devcontainer.json` from 0.6 (`"postStartCommand": "sudo /usr/local/bin/devcon-firewall"`)
  is refused; set the command `run` prints, commit, then `git devcon down --rm && git devcon run`.
- `devcon-firewall` only adds allowlisted domains to the reference ipset (`ipset add -exist`), as an
  `&& sudo /usr/local/bin/devcon-firewall` step that `init` writes only when an allowlist has entries;
  `run` refuses entries without the step. No lockdown, no marker file.
- Allowlist changes apply when the container starts (`down`, then `run`), no longer on every `run`.
- `run` checks the firewall before starting the agent (OUTPUT DROP, ESTABLISHED and allowed-domains rules,
  api.anthropic.com reachable, example.com not, short timeouts); on failure, or when `devcontainer up` fails,
  the agent is not started, the container is stopped and the error names the problem. `shell` warns.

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

## v0.5
- Renamed from git-airlock: command `git devcon` / `git-devcon`, in-container helper `devcon pull|push`,
  env `DEVCON_*`, home `~/.git-devcon`, mounts `/devcon/in` and `/devcon/out`, ref `devcon/agent/work`.
- Migrating: install the new script, run `git devcon init` in each project (fresh agent clone under
  `~/.git-devcon`), recreate the container with `git devcon run`; then delete `~/.git-airlock` and the
  old `git-airlock` binary.

## v0.4
- `merge` is folded into `in`: one command fetches, checks, scans and puts the changes in your working
  tree uncommitted. BLOCK findings stop it before any file is written (`in --accept-risky`).
- `in` refuses to apply over an unfinished merge, a dirty tree or another branch, and says what to do;
  the bundle is still fetched into `devcon/agent/work` for `review`.

## v0.3
- `merge` leaves the agent's changes in your working tree uncommitted (review in `git status` / IDE,
  then `git commit --no-edit` or `git merge --abort`); the risk gate runs before any file is written.
- `in` prints the risk scan; `review` also shows the full diff; `shell` = bash in /workspace.
- Risk scan: NUL-separated paths; BLOCK adds .claude/, .mcp.json, .lfsconfig, linter/test configs
  (*.config.{js,cjs,mjs,ts}, .eslintrc.{js,cjs}, conftest.py, setup.py).
- `out` writes the bundle outside the agent-writable inbox and renames it in.

## v0.2
- devcontainer = Anthropic's reference `.devcontainer` (Dockerfile + egress firewall) vendored at a pinned tag (`DEVCON_DC_TAG`), unmodified. git-devcon adds mounts/env via `devcontainer up --mount/--remote-env` (untested with a real Docker).
- `git-devcon info` shows paths, devcontainer version and how to enter; printed after `init`.
- Works as `git-devcon` or `git devcon`.
