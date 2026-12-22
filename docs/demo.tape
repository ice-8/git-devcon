# Records docs/demo.gif with VHS (https://github.com/charmbracelet/vhs):  vhs docs/demo.tape
# Runs for real: needs docker, the devcontainer CLI and git-devcon in PATH. Build the base image
# first (any `git devcon run`), or the build lands in the recording. Uses its own DEVCON_HOME and
# repo (~/.git-devcon-demo, ~/devcon-demo/app); the agent is a stand-in that makes one commit.
# Afterwards: cd ~/devcon-demo/app && DEVCON_HOME=~/.git-devcon-demo git devcon down --rm,
# docker volume rm git-devcon-claude-app git-devcon-history-app, rm -rf ~/devcon-demo ~/.git-devcon-demo

Output docs/demo.gif
Set Shell bash
Set FontSize 15
Set Width 1200
Set Height 700
Set Padding 20
Set TypingSpeed 35ms

Hide
Type "export DEVCON_HOME=$HOME/.git-devcon-demo PS1='$ '"
Enter
Type "rm -rf ~/devcon-demo && mkdir -p ~/devcon-demo/app && cd ~/devcon-demo/app && git init -q -b main"
Enter
Type "echo '# app' > README.md && git add . && git commit -qm init && clear"
Enter
Show

Type "git devcon init | head -4"
Enter
Sleep 3s
Type "git add .devcon && git commit -qm 'git-devcon config'"
Enter
Sleep 1s

# stand-in agent: one commit, then `devcon push` (what Claude does at the end of a task)
Type `DEVCON_AGENT_CMD='bash -c "echo hello >> README.md && git commit -qam hello && devcon push"' git devcon run`
Enter
Wait+Screen@120s /sent 1 commit/
Sleep 2s

Type "git devcon in"
Enter
Sleep 4s
Type "git diff --cached"
Enter
Sleep 3s
Type "git commit -q --no-edit && git devcon out"
Enter
Sleep 3s
