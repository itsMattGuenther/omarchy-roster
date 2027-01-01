# omarchy-roster

Keeps several Omarchy computers in step. Each computer has its own list of what to install and what to ignore.

It works in the terminal. There is no bar widget yet.

It needs Omarchy 4, which comes with the tools it uses.

> **Early version.** It changes settings and installs apps. It asks first and keeps backups, but look at `--dry-run` before you trust it.

## Install

```sh
curl -fL -o /tmp/omarchy-roster https://github.com/itsMattGuenther/omarchy-roster/releases/latest/download/omarchy-roster
install -Dm755 /tmp/omarchy-roster ~/.local/bin/omarchy-roster
```

To remove it, delete `~/.local/bin/omarchy-roster`, `~/.config/omarchy-roster`, `~/.local/share/omarchy-roster` and `~/.local/state/omarchy-roster`. The last one holds your backups.

## Use

On the computer that already has your setup:

```sh
omarchy-roster init                # asks for a name and how to share
omarchy-roster publish --dry-run   # look first
omarchy-roster publish             # tick what to share
```

`init` can make a private repo called `omarchy-roster-data` in your own GitHub account, if `gh` is signed in. Any other private git repo works too. It refuses a repo that anyone can open.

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

## Test

```sh
blood test
BLOOD_CPU=generic blood build -o omarchy_roster && bash tests/two-computers.sh
```

## License

[MIT](LICENSE)
