# omarchy-roster

Keeps several Omarchy computers in step. Each computer has its own list of what to install and what to ignore.

It is an app with its own window, and a terminal command that does the same things. The window uses the colors and font of your Omarchy theme.

It needs Omarchy 4, which comes with the tools it uses.

> **Still in development.** It has been tested on simulated computers and runs on one real one. Setting up a real second computer with it has not been tried yet. It changes settings and installs apps. It asks first and keeps backups, but look at `--dry-run` before you trust it.

## Install

```sh
cd /tmp
curl -fLO https://github.com/itsMattGuenther/omarchy-roster/releases/latest/download/omarchy-roster-linux-x86_64.tar.gz
tar xf omarchy-roster-linux-x86_64.tar.gz
omarchy-roster-linux-x86_64/install.sh
```

Then open **Omarchy Roster** from the app launcher. Everything goes in your home folder, without sudo.

The first screen asks for two things:

1. **A name** for this computer, different on each one.
2. **Where to keep the list.** Either your GitHub account, where it makes a private repo called `omarchy-roster-data`, or another private repo of your own. That can be on GitHub (`me/my-setup`), GitLab, or your own server.

To use GitHub, press **Sign in to GitHub** when it asks. It installs the GitHub command if it is missing. In a terminal the same is `omarchy-pkg-add github-cli && gh auth login`.

It refuses a repo that anyone can read, and a repo that holds other files. It can only check for public access when the repo has a web address, so look twice on your own server.

On a computer without a screen, only the terminal command is needed:

```sh
curl -fL -o /tmp/omarchy-roster https://github.com/itsMattGuenther/omarchy-roster/releases/latest/download/omarchy-roster
install -Dm755 /tmp/omarchy-roster ~/.local/bin/omarchy-roster
```

To remove it, run `~/.local/lib/omarchy-roster/install.sh --remove`. That keeps your settings and backups, in the folders named `omarchy-roster` in `~/.config`, `~/.local/share` and `~/.local/state`.

## The window

![The omarchy-roster window, with a list of apps and settings to tick](docs/window.png)

- **This computer** lists what you installed or changed here, and whether each thing is on GitHub. Tick what you want and press Send. Nothing is sent by itself.
- **New and updates** shows what your other computers sent. Tick what this computer should have, save, then review and apply.
- **Everything**, or one kind of item, shows the whole shared list. Untick something to ignore it here.
- **GitHub repo** shows where the list is, and moves it to another repo. You see what will happen first. The old repo is kept, and your other computers are asked to follow.
- **Undo last apply** puts back the files it replaced.

Installing apps opens a terminal window, because that asks for your password. Keys: arrows to move (or `j` and `k`), space to tick, `/` to search, Ctrl+R to check again, Ctrl+Q to close.

The window does not work with screen readers yet. The terminal command does everything it does.

## In the terminal

On the computer that already has your setup:

```sh
omarchy-roster init                # asks for a name and how to share
omarchy-roster publish --dry-run   # look first
omarchy-roster publish             # tick what to share
```

`init` uses your GitHub account or any other private git repo. To keep the list somewhere else later, run `omarchy-roster move me/other-repo`.

On each other computer:

```sh
omarchy-roster init                # a different name, the same place to share
omarchy-roster choose              # tick what this computer should have
omarchy-roster apply --dry-run     # look first
omarchy-roster apply
```

After that, run `publish` where you change something and `apply` where you want it. `omarchy-roster help` lists every command.

```mermaid
flowchart LR
    A[Main computer] -->|publish: tick what to share| R[(Your private git repo)]
    R -->|choose: tick what you want| B[Laptop]
    R -->|choose: tick what you want| C[Server]
    B -->|apply: preview, back up, change| B
    C -->|apply: preview, back up, change| C
```

## What it covers

| Kind | What | How it gets to another computer |
|---|---|---|
| `package`, `aur` | Apps you installed beyond the Omarchy standard set | Omarchy's own package commands |
| `plugin`, `theme` | Ones that came from git | Cloned from the same address, with your own edits put on top |
| `folder` | Your own plugins and themes | Copied |
| `file` | Hyprland, Omarchy, terminal and mise settings | Copied |
| `custom` | Anything else | The install command you give it |

Add another settings file with `omarchy-roster publish file:.config/some/file`.

Share an app that has its own installer:

```sh
omarchy-roster custom myapp 'command -v myapp' 'git clone https://example.com/myapp ~/myapp && ~/myapp/install.sh'
```

`apply` prints that command before it runs it.

## Lines for some computers only

Mark a block in any settings file:

```lua
-- roster: only desktop, server
o.exec_on_start("systemctl --user start --no-block dictate.service")
-- roster: end
```

`roster: not laptop` also works. Other computers get the file without that block. Publish a file like this from a computer that has all of it.

In `shell.json`, widgets for plugins a computer does not have are left out automatically.

## Safety

- `apply` shows its plan and asks first. Old files go to `~/.local/state/omarchy-roster/backups/`.
- `omarchy-roster undo` puts back the files that the last `apply` replaced.
- A file you edited is left alone until you publish it or name it in `apply`.
- Files that look like they hold a key, token or password are held back. This is a guess based on names and contents, so keep the repo private and read the list before you share.
- System packages are left out. Hardware-specific items and supporting packages start unticked.
- Skipping an item never uninstalls or deletes it.
- Anyone who can write to the repo can change what your computers install. Treat access to it like access to the computers.

## Not covered yet

- Which theme is active, and default apps
- Apps installed with npm, cargo, or a download script, unless mise or a `custom` entry covers them
- Removing something everywhere
- Undoing app installs, or removing files that were new

## Build it yourself

You need [Blood](https://blood-lang.org). It downloads the exact version this project uses, about 136 MB.

```sh
BLOOD_CPU=generic blood build -o omarchy_roster
```

`BLOOD_CPU=generic` lets the program run on older processors.

The window is the separate program in `app/`. It also needs Clang 19 or newer and [wgpu-native](https://github.com/gfx-rs/wgpu-native/releases) 29, with Clang told where to find it. `app/packaging/pack.sh` builds both and makes the download.

## Test

```sh
blood test && (cd app && blood test)
BLOOD_CPU=generic blood build -o omarchy_roster && bash tests/two-computers.sh
```

## License

[MIT](LICENSE)
