#!/bin/sh
# Sends the newest tmux copy to the clipboard of ONE attached client: the
# person who pressed the copy key. Called from the copy-mode bindings in
# tmux.conf with that client's name, so a shared session never overwrites
# anyone else's clipboard.
#
# It goes out through that client's terminal (OSC 52). A temporary named
# buffer carries it, so the paste history does not collect duplicates.
client=$1
[ -n "$client" ] || exit 0
# The prefix key as people type it, e.g. "C-a" -> "Ctrl-a"
prefix=$(tmux show-options -gv prefix 2>/dev/null | sed 's/^C-/Ctrl-/')
if tmux save-buffer - 2>/dev/null \
        | tmux load-buffer -w -t "$client" -b dotfiles-clip - 2>/dev/null; then
    size=$(tmux show-buffer -b dotfiles-clip 2>/dev/null | wc -c | tr -d ' ')
    tmux delete-buffer -b dotfiles-clip 2>/dev/null
    # Shown on the presser's status line only. tmux cannot tell whether their
    # terminal accepted it, so always say where the help is.
    tmux display-message -c "$client" -d 4000 \
        "Sent $size bytes to your clipboard. Not there? Press ${prefix:-prefix} then Y" 2>/dev/null
else
    # tmux older than 3.2 cannot target one client's clipboard
    tmux display-message -c "$client" \
        "Copied inside tmux only. Press ${prefix:-prefix} then Y for how to fetch it" 2>/dev/null
fi
exit 0
