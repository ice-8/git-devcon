# git-devcon

One bash script (`git-devcon`) plus the files it uses in `lib/` and its selftest in `test/selftest.sh`;
no code generated from heredocs inside the script. Bash 3.2 compatible (stock macOS): no bash 4 features, no new dependencies.
Do not add commands or features beyond what was discussed; the script was already trimmed once as overloaded.

## Versioning
- Version lives in one place: `VERSION=` at the top of `git-devcon`. `--version` prints it.
- Semver, 0.x: minor (0.3 -> 0.4) when behavior, commands, flags, output that people rely on, or the
  threat model change; patch (0.3.0 -> 0.3.1) for bug fixes.
  Changes that do not touch the tool's behavior (README, docs/, CLAUDE.md, comments, selftest only):
  no bump and no CHANGELOG entry.
- One bump per delivery, not per commit: if `VERSION` already differs from `main`, do not bump again
  unless the change grew from patch to minor.
- Every bump gets a `## vX.Y` (or `vX.Y.Z`) section at the top of CHANGELOG.md (newest first): what changed for the user
  (mark breaking changes). README.md describes only the current behavior, no version history.

## Before `devcon push`
- `bash ./git-devcon selftest` passes (set TMPDIR to an existing dir); new behavior gets a selftest check.
- README matches the code: command list, env vars, check count in "Limitations".
