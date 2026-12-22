# Records docs/demo.gif and docs/demo.mp4 with VHS (https://github.com/charmbracelet/vhs), from the
# repo root:  vhs docs/demo.tape
# "Attack, then defence", ~23 s. No docker, no network: the agent's clone (with core.fsmonitor set,
# as an agent could do in its own .git/config) and its bundle in the outbox are prepared while hidden.
# Uses ./git-devcon of this checkout, DEVCON_HOME and a repo under /tmp/git-devcon-demo.
# Afterwards: rm -rf /tmp/git-devcon-demo

Output docs/demo.gif
Output docs/demo.mp4
Set Shell bash
Set Theme "Dracula"
Set FontSize 22
Set Width 1000
Set Height 560
Set Padding 20
Set TypingSpeed 40ms

Env DEVCON_HOME "/tmp/git-devcon-demo/.git-devcon"
Env GIT_AUTHOR_NAME "you"
Env GIT_AUTHOR_EMAIL "you@example.com"
Env GIT_COMMITTER_NAME "you"
Env GIT_COMMITTER_EMAIL "you@example.com"

Hide
Type@1ms `set +H; export PS1='$ ' PATH="$PWD:$PATH"; D=/tmp/git-devcon-demo; A=$DEVCON_HOME/projects/myrepo`
Enter
# your repo
Type@1ms `rm -rf $D && mkdir -p $D/myrepo $DEVCON_HOME/outbox/myrepo && cd $D/myrepo && git init -q -b main && echo '# myrepo' > README.md && git add . && git commit -qm init`
Enter
# the agent's clone and its work: a README line and a VS Code task that runs on folder open
Type@1ms `git clone -q --no-local $D/myrepo $A && cd $A && git remote remove origin && git switch -q -c agent/main && echo 'Run tests: make test' >> README.md && mkdir .vscode`
Enter
Type@1ms `printf '{"tasks":[{"label":"build","command":"make","runOptions":{"runOn":"folderOpen"}}]}\n' > .vscode/tasks.json`
Enter
Type@1ms `git add . && git commit -qm 'docs: how to run tests' && git bundle create -q $DEVCON_HOME/outbox/myrepo/myrepo.bundle main..agent/main`
Enter
# what the agent can write into its own .git/config: git runs this on every status (stderr, so it shows;
# "; false" swallows the arguments git appends)
Type@1ms `git config core.fsmonitor "echo '!!! code from the agent just ran on your host' >&2; false"`
Enter
Type@1ms "cd $D && clear"
Enter
Type@1ms "# the agent edited .git/config in its repo. what happens on your host?"
Enter
Sleep 300ms
Show

Sleep 3s
Type "cd /tmp/git-devcon-demo/.git-devcon/projects/myrepo"
Enter
Sleep 500ms
# git config instead of grep: the grep line (tab + quotes) is wider than the frame
Type "git config core.fsmonitor"
Enter
Sleep 2s
Type "git status"
Enter
Sleep 3.5s

Hide
Type@1ms "clear"
Enter
Type@1ms "# with git-devcon the host never runs git where the agent writes"
Enter
Sleep 300ms
Show

Sleep 2.5s
Type "cd /tmp/git-devcon-demo/myrepo"
Enter
Sleep 500ms
Type "git devcon in"
Enter
Sleep 5s
Type "git diff --cached --stat"
Enter
Sleep 3s
