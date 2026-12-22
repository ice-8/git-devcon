# Security

git-devcon is a security boundary between your host and a coding agent, so a hole in it matters.

## Reporting a vulnerability
Please report privately through GitHub: <https://github.com/ice-8/git-devcon/security/advisories/new>
(the **Security** tab, then **Report a vulnerability**). Do not open a public issue for it.

Useful to include: the git-devcon version (`git devcon --version`), host OS, git and docker versions,
and the steps or the bundle/clone that shows the problem. In scope: anything that lets the agent run
code on the host, change your repo without `in`, or get past the container's firewall or mounts.
Known limits are listed under "Threat model" and "Limitations" in the README.

Only the latest version gets fixes.
