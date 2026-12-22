# Records docs/demo.gif and docs/demo.mp4 with VHS (https://github.com/charmbracelet/vhs), from the
# repo root:  vhs docs/demo.tape
# "Attack, then defence", ~23 s, one attack: the agent's clone has core.fsmonitor = .git/pwned (a script
# in its own .git/, which an agent can write). Scene 1: git status in the clone runs it. Scene 2:
# git devcon in + git status in your repo: nothing runs, the agent's change is staged.
# No docker, no network: clone and bundle are prepared while hidden. Uses ./git-devcon of this
# checkout, DEVCON_HOME and repos under /tmp/git-devcon-demo.  Afterwards: rm -rf /tmp/git-devcon-demo

Output docs/demo.gif
Output docs/demo.mp4
Set Shell zsh
Set Theme "Dracula"
Set FontSize 24
Set Width 1000
Set Height 560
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
# prompt: red "agent-clone $" in the clone, green "my-repo $" in your repo. FINAL, once set, is printed
# after the next git status (so the closing line needs no command on screen)
Type@1ms `preexec() { LAST=$1 }; precmd() { case $PWD in $A) P='%F{red}agent-clone $%f ';; $D/my-repo) P='%F{green}my-repo $%f ';; *) P='$ ';; esac; [[ -n $FINAL && $LAST == 'git status'* ]] && { print -P $FINAL; FINAL= } }; PROMPT='$P'`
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
# git runs it on every status; exit 1 makes git try it once more, so the line shows twice.
Type@1ms `printf '#!/bin/sh\nprintf "\\033[1;31m!!! code from the agent ran on your host\\033[0m\\n" >&2\nexit 1\n' > .git/pwned && chmod +x .git/pwned && git config core.fsmonitor .git/pwned`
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
Type@1ms `FINAL='%F{yellow}# same agent, same .git/config. nothing ran on your host.%f'; cd $D/my-repo && clear && print -P '%F{yellow}# with git-devcon the host never runs git where the agent writes%f'`
Enter
Sleep 300ms
Show

Sleep 2.5s
Type "git devcon in"
Enter
Sleep 5s
# --short: the full status of an unfinished merge would not fit the frame
Type "git status --short"
Enter
Sleep 4s
