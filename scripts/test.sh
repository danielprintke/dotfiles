#!/bin/bash
# Renders the dotfiles into .test/home inside this project and syntax-checks the
# result. Never touches the real home directory or the real chezmoi config.
#
#   scripts/test.sh            render files only (no scripts, no downloads)
#   scripts/test.sh externals  also fetch oh-my-zsh, plugins, tpm, fugitive
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
cz="$root/.bin/chezmoi"
t="$root/.test"
dest="$t/home"

if [ ! -x "$cz" ]; then
    echo "missing $cz (project-local chezmoi binary)" >&2
    exit 1
fi

exclude="scripts,externals"
[ "${1-}" = "externals" ] && exclude="scripts"

run() {
    "$cz" --source "$root" --destination "$dest" --config "$t/chezmoi.toml" \
          --persistent-state "$t/chezmoistate.boltdb" --cache "$t/cache" "$@"
}

mkdir -p "$dest"
run init --config-path "$t/chezmoi.toml" --promptDefaults
run apply --force --exclude="$exclude"

echo "--- rendered into $dest"
(cd "$dest" && find . -path ./.oh-my-zsh -prune -o -path ./.tmux/plugins -prune -o -path ./.vim -prune -o \( -type f -o -type l \) -print | sort)

fail=0
check() { if "$@"; then echo "ok    $*"; else echo "FAIL  $*"; fail=1; fi; }

echo "--- syntax"
check zsh -n "$dest/.zshrc"
check zsh -n "$dest/.dotfiles/aliases"
check bash -n "$dest/.tmux/yank.sh"
check bash -n "$dest/.tmux/renew_env.sh"
if command -v tmux >/dev/null 2>&1; then
    # Parse only (-n), on an isolated server, with HOME pointed at the test folder
    check env HOME="$dest" tmux -L dotfiles-test -f /dev/null start-server \; source-file -n "$dest/.tmux/tmux.conf" \; kill-server
fi
if command -v pwsh >/dev/null 2>&1; then
    check pwsh -NoProfile -Command "\$e=\$null; [void][System.Management.Automation.Language.Parser]::ParseFile('$dest/.config/powershell/profile.ps1',[ref]\$null,[ref]\$e); if (\$e.Count) { \$e | Out-String | Write-Host; exit 1 }"
fi

echo "--- leftover hardcoded home paths or template braces in rendered files"
# Only the files chezmoi wrote: the sandbox home also collects history and caches.
leaks=$(run managed --include=files --exclude=externals --path-style=absolute \
          | tr '\n' '\0' | xargs -0 grep -nIE '/Users/[a-z]+|\{\{' 2>/dev/null | grep -v '#{' || true)
if [ -n "$leaks" ]; then
    printf '%s\n' "$leaks" | head -20
    fail=1
else
    echo "ok    none"
fi

exit $fail
