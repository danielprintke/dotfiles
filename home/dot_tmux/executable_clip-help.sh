#!/bin/sh
# Explains how to get a tmux copy into your own clipboard when it did not
# arrive by itself. Bound to prefix + Y in tmux.conf. Shown in a popup on the
# screen of the person who asked only (tmux 3.2+), and it stays up until a key
# is pressed; on older tmux it opens in the pane instead (q closes it).
#
#   clip-help.sh <client-name>     open the help for that client
#   clip-help.sh --show            print the help and wait for a key

show() {
    sock=$(tmux display-message -p '#{socket_path}' 2>/dev/null)
    case $sock in
        "$HOME"/*) sockarg=" -S ~${sock#"$HOME"}" ;;
        /tmp/tmux-*/default|"") sockarg="" ;;
        *) sockarg=" -S $sock" ;;
    esac
    host=$(hostname 2>/dev/null)
    ip=$(hostname -I 2>/dev/null | awk '{print $1}')
    cat <<TEXT

  COPY DID NOT REACH YOUR CLIPBOARD?

  The text is still held by tmux on this host. To fetch it, open a new
  terminal tab ON YOUR OWN MAC (not in this session) and run:

    ssh HOST 'tmux$sockarg save-buffer -' | pbcopy

  Replace HOST with whatever you normally type after "ssh" to reach this
  box (this is $(id -un)@${host:-?}${ip:+, $ip}).
  Nothing needs installing. Then paste as usual.

  To select the command above with the mouse, hold Option while dragging
  (iTerm2, Terminal) or Shift (most other terminals).

  To make copies arrive by themselves in iTerm2, tick:
    Settings > General > Selection >
    "Applications in terminal may access clipboard"

TEXT
}

case ${1-} in
    --show)
        show
        printf '  Press Enter to close. '
        read -r _
        ;;
    *)
        client=${1-}
        # A popup is private to one client. No popups before tmux 3.2: print
        # instead, which run-shell shows in the pane until q is pressed.
        if [ -z "$client" ] || ! tmux display-popup -c "$client" -w 76 -h 24 -E "$0 --show" 2>/dev/null; then
            show
        fi
        ;;
esac
exit 0
