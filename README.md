# dotfiles

My shell, terminal and editor setup for macOS, Debian (laptops, cloud VMs, WSL)
and Windows, managed with [chezmoi](https://www.chezmoi.io).

What you get: zsh with oh-my-zsh, powerlevel10k and fzf-tab; tmux with tpm
plugins; vim with fugitive; aliases; a PowerShell profile. A Nerd Font is
required in the terminal (MesloLGS NF or similar).

## Set up a machine

macOS and Linux (no root needed; installs chezmoi to `~/.local/bin`):

    sh -c "$(curl -fsLS get.chezmoi.io/lb)" -- init --apply <github-user>

Unattended or throwaway hosts (accept every default, no questions):

    sh -c "$(curl -fsLS get.chezmoi.io/lb)" -- init --apply --promptDefaults <github-user>

Windows (PowerShell), then repeat the Linux line inside WSL Debian:

    winget install twpayne.chezmoi
    chezmoi init --apply <github-user>

`init` asks a few things once per machine: git name, git email, on Linux
whether to attach to tmux automatically on SSH login (and that session's name,
default `<hostname>_tmux`, plus whether tmux keeps a forwarded SSH agent usable
across reconnects), and which
secrets backend to use. Answers are kept in `~/.config/chezmoi/chezmoi.toml`
on that machine, not in this repo.

## Day to day

| Task | Command |
|---|---|
| Edit a dotfile and apply it | `chezmoi edit --apply ~/.zshrc` |
| See what would change | `chezmoi diff` |
| Pull the latest and apply | `chezmoi update` |
| Commit and push an edit | `chezmoi cd`, then git as usual |
| Start managing a new file | `chezmoi add ~/.somefile` |
| Re-ask the init questions | `chezmoi init --prompt` |

Edit the source, not the file in your home directory: direct edits are
overwritten by the next apply (`chezmoi diff` shows them first).

## How it is organised

- `home/` is the chezmoi source (`.chezmoiroot`). `dot_x` becomes `~/.x`;
  `.tmpl` files are templates.
- `home/.chezmoi.toml.tmpl` works out the OS, WSL, root/sudo and Homebrew
  prefix, and asks the init questions.
- `home/.chezmoiexternal.toml.tmpl` downloads oh-my-zsh, powerlevel10k, the
  zsh plugins and vim-fugitive (tpm is cloned by the tmux plugin script). Bump a version by editing its URL.
- `home/.chezmoidata/packages.yaml` lists the packages each OS needs; a script
  installs the missing ones (and only reports them where there is no sudo).
- `home/.chezmoiignore` keeps OS-specific files off the wrong OS.

## Per-machine differences

Templates branch on `.chezmoi.os`, `.is_wsl`, `.is_debian` and on which tools
exist. For anything specific to one machine, use the unmanaged drop-ins:

- `~/.dotfiles/local.d/*.zsh` sourced at the end of `~/.zshrc`
- `~/.tmux/local.conf` sourced by `~/.tmux/tmux.conf` before plugins load
- `~/.gitconfig.local` included by `~/.gitconfig`
- `~/.config/powershell/local.ps1` sourced by the PowerShell profile

Work-specific content lives in a separate private repo that fills those
drop-ins, applied with the `chezmoi-work` command (`~/.local/bin/chezmoi-work`) (same commands as chezmoi).

## Copying from tmux over SSH

Pressing Enter or `y` on a selection in tmux copy mode puts it in the clipboard
of the person who pressed the key, on their own machine, through their terminal
(OSC 52). Other people attached to the same session are not affected, and tmux
adds no size limit. 

If a terminal does not support it, pull the latest tmux copy from your own
Mac instead. Nothing needs installing; `ssh` and `pbcopy` are part of macOS:

    ssh <host> 'tmux -S ~/.tmux/tmux.socket save-buffer -' | pbcopy

On a machine with these dotfiles, `tclip <host>` does the same.
Inside tmux on the remote host, prefix + `Y` shows these instructions in a
popup that stays up until dismissed, on your screen only.

## Secrets

Nothing secret is stored here. `home/.chezmoidata/secrets.yaml` maps
environment variable names to password-manager item names; at apply time the
values are read from LastPass (macOS, `lpass` CLI) or Bitwarden (Windows, `bw`
CLI) into `~/.dotfiles/secrets.env` (mode 600). Create the item under the same
name in both vaults.

Linux hosts have no password manager: they skip those entries. If one needs a
secret, put it in `~/.dotfiles/secrets.local` on that host (`chmod 600`).

`~/.ssh/config` and tmux logging/resurrect data are deliberately not managed.

## Testing changes safely

    scripts/test.sh

renders everything into `.test/home` inside this folder and syntax-checks it,
without touching the real home directory.
