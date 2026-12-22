# Diagrams

## The whole cycle
Only bundle files cross between your repo and the agent's clone.

```mermaid
sequenceDiagram
    actor You
    participant H as git-devcon (host)
    participant B as inbox / outbox (bundle files)
    participant C as Container (agent's clone)

    Note over You,C: init, once per project
    You->>H: git-devcon init
    H->>H: clone without remotes, branch agent/X (X = your current branch)
    H->>You: .devcon/ in your repo
    H->>B: inbox: X
    You->>You: review and commit .devcon/

    Note over You,C: run
    You->>H: git-devcon run
    H->>H: check .devcon/ (committed, firewall command present)
    H->>B: inbox: X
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
        B->>C: X, merged into agent/X (devcon pull switches to it)
        H->>C: start the agent
        C->>C: agent edits and commits
        C->>B: devcon push, outbox: agent/X
    end

    Note over You,C: in
    You->>H: git-devcon in
    B->>H: agent/X (you are on X)
    H->>H: verify, quarantine repo, strict fsck, risk scan
    alt bundle rejected or BLOCK findings
        H-->>You: nothing applied (after review: in --accept-risky for findings)
    else clean or accepted
        H->>You: changes staged, uncommitted (git diff --cached)
        You->>You: git commit --no-edit, or git merge --abort
    end

    Note over You,C: next round
    You->>H: git-devcon out
    H->>B: inbox: X again, or another branch you switched to
    C->>C: devcon pull, continue
```

## Container lifecycle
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

