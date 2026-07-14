#!/usr/bin/env sh
set -u

# Remove only detached workcells owned by the isolated LUNI tmux server.
# Future sessions are handled by tmux's native destroy-unattached policy; this
# sweep exists for sessions left behind by older releases or interrupted hooks.
socket_name=${1:-astreo-luni}

command -v tmux >/dev/null 2>&1 || exit 0

tmux -L "$socket_name" list-sessions \
  -F '#{session_id} #{session_name} #{session_attached}' 2>/dev/null |
while read -r session_id session_name attached; do
  case "$session_name:$attached" in
    workcell-*:0)
      # Recheck attachment state inside tmux before killing to avoid racing a
      # client that attached after list-sessions returned.
      tmux -L "$socket_name" if-shell -F -t "${session_id}:" \
        '#{==:#{session_attached},0}' \
        "kill-session -t $session_id" 2>/dev/null || true
      ;;
  esac
done
