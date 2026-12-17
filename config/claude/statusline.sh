#!/bin/sh
# Claude Code status line (linked to ~/.claude/statusline.sh by install.sh, statusLine in ~/.claude/settings.json, on the tower and on nixos-server):
# the machine first, in its colour (server teal like its kitty frame, config/kitty/claude-server.conf;
# tower Claude orange), then the model and the folder. Claude Code sends the session as JSON on stdin;
# plain sed, since the server has no jq.
input=$(cat)
field() { printf '%s' "$input" | tr -d '\n' | sed -n "s/.*\"$1\": *\"\([^\"]*\)\".*/\1/p"; }

case "$(hostname)" in
    *server*) label="󰒋 server" colour="111;183;168" ;;
    *tower*)  label="󰇄 tower"  colour="217;119;87" ;;
    *)        label="$(hostname)" colour="176;174;165" ;;
esac

model=$(field display_name)
dir=$(field current_dir | sed "s|^$HOME|~|")
printf '\033[1;38;2;%sm%s\033[0m  \033[2m%s  %s\033[0m' "$colour" "$label" "$model" "$dir"
