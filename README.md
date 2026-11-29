# dotconfig

Shell and [mise](https://mise.jdx.dev) configuration, laid out relative to the home directory.

| Path | Purpose |
|---|---|
| `.bashrc` | Puts mise on `PATH` and activates it |
| `.config/mise/config.toml` | Global tools, pinned to exact versions |
| `.config/mise/mise.lock` | Download URLs and checksums for linux-x64 |
| `.local/bin/dotconfig-sync` | Copies the three files above into this repo, commits and pushes |
| `.local/bin/scan-sensitive` | Refuses files that look like they hold secrets or personal details |
| `.config/systemd/user/dotconfig-sync.*` | Runs the sync on file changes and every 15 minutes |

## How the sync behaves

- It is one-way. The files in the home directory are the source of truth, so edit those, not the copies here.
- Any change to the three files is synced, including `mise use`, `mise upgrade`, `mise lock` and hand edits.
- If the scan matches, nothing is committed and a desktop notification appears. The scan is a pattern list and cannot recognise every secret.
- It pushes all unpushed commits on `main`. If GitHub has commits this machine lacks, the push fails until you run `git pull --rebase`.
- Changes to the scripts, units and this README are committed by hand.

## Set up on a machine

Requires Linux with systemd, git, mise and push access to the repository. Clone to `~/dotconfig`, the path the service expects:

```bash
git clone https://github.com/pegahcarter/dotconfig.git ~/dotconfig
```

Back up any existing files, then copy these into place:

```bash
cd ~/dotconfig && cp --parents .bashrc .config/mise/config.toml .config/mise/mise.lock ~/
```

Install the tools:

```bash
mise install --locked
```

Give commits a GitHub noreply address (find yours under GitHub's email settings):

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
