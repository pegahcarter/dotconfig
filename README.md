# dotconfig

Shell, Git, [mise](https://mise.jdx.dev) and coding agent configuration, laid out relative to the home directory.

| Path | Purpose |
|---|---|
| `.bashrc` | Puts mise on `PATH` and activates it |
| `.bash_aliases` | Shell aliases |
| `.gitconfig` | GitHub login through `gh`, and an include of `~/.gitconfig.local` |
| `.claude/CLAUDE.md` | Global instructions for Claude Code |
| `.codex/AGENTS.md` | Symlink to `.claude/CLAUDE.md`, so Codex reads the same instructions |
| `.config/mise/config.toml` | Global tools, pinned to exact versions |
| `.config/mise/mise.lock` | Download URLs and checksums for linux-x64 |
| `.local/bin/dotconfig-sync` | Copies the synced files into this repo, commits and pushes |
| `.local/bin/scan-sensitive` | Refuses files that look like they hold secrets or personal details |
| `.config/systemd/user/dotconfig-sync.*` | Runs the sync on file changes and every 15 minutes |

## How the sync behaves

- The synced files are the ones listed in `FILES` in `dotconfig-sync`.
- It is one-way. The files in the home directory are the source of truth, so edit those, not the copies here.
- Any change to a synced file is published, including `mise use`, `mise upgrade`, `git config --global` and hand edits.
- If the scan matches, nothing is committed and a desktop notification appears. The scan is a pattern list and cannot recognise every secret.
- Personal Git settings belong in `~/.gitconfig.local`, which is not synced.
- It pushes all unpushed commits on `main`. If GitHub has commits this machine lacks, the push fails until you run `git pull --rebase`.
- Changes to the scripts, units, the `AGENTS.md` symlink and this README are committed by hand.

## Set up on a machine

Requires Linux with systemd, git, mise and push access to the repository. Clone to `~/dotconfig`, the path the service expects:

```bash
git clone https://github.com/pegahcarter/dotconfig.git ~/dotconfig
```

Back up any existing files, then copy these into place:

```bash
cd ~/dotconfig && cp -P --parents .bashrc .bash_aliases .gitconfig .claude/CLAUDE.md .codex/AGENTS.md .config/mise/config.toml .config/mise/mise.lock ~/
```

Install the tools:

```bash
mise install --locked
```

Create your Git identity file:

```bash
git config --file ~/.gitconfig.local user.name "YOUR NAME"
```

```bash
git config --file ~/.gitconfig.local user.email "YOUR EMAIL"
```

Log in to GitHub. The copied `.gitconfig` already uses this login, so skip `gh auth setup-git`:

```bash
mise exec -- gh auth login --hostname github.com --git-protocol https --web
```

Give commits in this repo a GitHub noreply address (find yours under GitHub's email settings):

```bash
git -C ~/dotconfig config user.email "ID+USERNAME@users.noreply.github.com"
```

Link the scripts:

```bash
mkdir -p ~/.local/bin && ln -s ~/dotconfig/.local/bin/{dotconfig-sync,scan-sensitive} ~/.local/bin/
```

Start the sync:

```bash
systemctl --user link ~/dotconfig/.config/systemd/user/dotconfig-sync.service && systemctl --user enable --now ~/dotconfig/.config/systemd/user/dotconfig-sync.{path,timer}
```

## Check on it

```bash
systemctl --user status dotconfig-sync.path dotconfig-sync.timer
```

```bash
journalctl --user -u dotconfig-sync
```
