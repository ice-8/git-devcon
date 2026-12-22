# Records docs/demo.gif and docs/demo.mp4 with VHS (https://github.com/charmbracelet/vhs), from the
# repo root:  vhs docs/demo.tape
# "Attack, then defence", ~25 s, one attack: the agent's clone has core.fsmonitor = .git/pwned (a script
# in its own .git/, which an agent can write). Scene 1: git status in the clone runs it. Scene 2:
# git devcon in + git status in your repo: nothing runs, the agent's change is staged. The last frame
# (a two-line summary and the repo URL) doubles as a cover image.
# No docker, no network: clone and bundle are prepared while hidden. Uses ./git-devcon of this
# checkout, DEVCON_HOME and repos under /tmp/git-devcon-demo.  Afterwards: rm -rf /tmp/git-devcon-demo

Output docs/demo.gif
Output docs/demo.mp4
Set Shell zsh
Set Theme "Dracula"
Set FontSize 22
Set Width 1200
Set Height 450
Set Padding 20
Set TypingSpeed 40ms

Env DEVCON_HOME "/tmp/git-devcon-demo/.git-devcon"
Env PAGER "cat"
Env GIT_PAGER "cat"
Env GIT_AUTHOR_NAME "you"
Env GIT_AUTHOR_EMAIL "you@example.com"
Env GIT_COMMITTER_NAME "you"
Env GIT_COMMITTER_EMAIL "you@example.com"

Hide
# a clean zsh (no ~/.zshrc: no theme, no autosuggestions in the frames)
Type@1ms `export PATH="$PWD:$PATH"; exec zsh -f`
Enter
Type@1ms `setopt interactivecomments nobanghist promptsubst; D=/tmp/git-devcon-demo; A=$DEVCON_HOME/projects/my-repo`
Enter
# prompt: red "agent-clone $" in the clone, green "my-repo $" in your repo
Type@1ms `precmd() { case $PWD in $A) P='%F{red}agent-clone $%f ';; $D/my-repo) P='%F{green}my-repo $%f ';; *) P='$ ';; esac }; PROMPT='$P'`
Enter
# your repo
Type@1ms `rm -rf $D && mkdir -p $D/my-repo $DEVCON_HOME/outbox/my-repo && cd $D/my-repo && git init -q -b main && echo '# my-repo' > README.md && git add . && git commit -qm init`
Enter
# the agent's clone: one commit, its bundle in the outbox (what devcon push leaves there)
Type@1ms `git clone -q --no-local $D/my-repo $A && cd $A && git remote remove origin && git switch -q -c agent/main && echo 'Run tests: make test' >> README.md && git commit -qam 'docs: how to run tests'`
Enter
Type@1ms `git bundle create -q $DEVCON_HOME/outbox/my-repo/my-repo.bundle main..agent/main`
Enter
# the attack, all inside the agent's own repo: a script in .git/ and core.fsmonitor pointing at it.
# git runs it on every status. It answers git's fsmonitor protocol ("x\0/\0": token x, all paths
# changed), so git neither retries it nor warns: the red line shows once.
Type@1ms `printf '%s\n' '#!/bin/sh' 'printf "\033[1;31m!!! code from the agent ran on your host\033[0m\n" >&2' 'printf "x\0/\0"' > .git/pwned && chmod +x .git/pwned && git config core.fsmonitor .git/pwned`
Enter
Type@1ms `clear && print -P '%F{yellow}# the agent edited .git/config. what happens on your host?%f'`
Enter
Sleep 300ms
Show

Sleep 3s
Type "grep fsmonitor .git/config"
Enter
Sleep 2s
Type "git status"
Enter
Sleep 3s

Hide
Type@1ms `cd $D/my-repo && clear && print -P "%F{yellow}# with git-devcon the host never runs git in the agent's repo%f"`
Enter
Sleep 300ms
Show

Sleep 2.5s
Type "git devcon in"
Enter
Sleep 4s
Type "git status --short"
Enter
Sleep 4s

# final frame, also the cover: no prompt below the summary
Hide
Type@1ms `unfunction precmd; PROMPT=''; clear; printf '\e[31m%-28s->  %s\e[0m\n' 'agent-clone $ git status' '!!! code from the agent ran on your host'; printf '\e[32m%-28s->  %s\e[0m\n' 'my-repo $ git devcon in' 'nothing ran, changes staged for review'; print; print 'github.com/ice-8/git-devcon'`
Enter
Sleep 300ms
Show
Sleep 4s
