#!/usr/bin/env sh
set -eu

root=${1:?package root required}
test_home=$(mktemp -d "${TMPDIR:-/tmp}/luni-install-check.XXXXXX")
trap 'rm -rf "$test_home"' EXIT HUP INT TERM

export HOME="$test_home/home"
export XDG_CONFIG_HOME="$HOME/.config"
export ZDOTDIR="$HOME"
export TMUX_TMPDIR="$test_home/tmux"
mkdir -p "$HOME" "$TMUX_TMPDIR"

backup_file_count() {
  find "$HOME" -type f -name '*.backup-*' | wc -l | tr -d ' '
}

ghostty_backup_count() {
  backup_root="$XDG_CONFIG_HOME/ghostty/astreo-backups"
  [ -d "$backup_root" ] || { printf '0\n'; return; }
  find "$backup_root" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' '
}

# A repeated shell install with identical generated content must not create
# another timestamped backup. A real user-file change must still be retained.
"$root/install-shell.sh" --fixed-dashboard --keep-conda-prompt >/dev/null
[ "$(backup_file_count)" = "0" ]
"$root/install-shell.sh" --fixed-dashboard --keep-conda-prompt >/dev/null
[ "$(backup_file_count)" = "0" ]
printf '\n# local Starship override\n' >> "$XDG_CONFIG_HOME/starship.toml"
"$root/install-shell.sh" --fixed-dashboard --keep-conda-prompt >/dev/null
[ "$(backup_file_count)" = "1" ]
"$root/install-shell.sh" --fixed-dashboard --keep-conda-prompt >/dev/null
[ "$(backup_file_count)" = "1" ]

# Ghostty follows the same rule for the managed config, package, and themes.
"$root/install.sh" >/dev/null
[ "$(ghostty_backup_count)" = "0" ]
"$root/install.sh" >/dev/null
[ "$(ghostty_backup_count)" = "0" ]
printf '\n# local Ghostty override\n' >> "$XDG_CONFIG_HOME/ghostty/config.ghostty"
"$root/install.sh" >/dev/null
[ "$(ghostty_backup_count)" = "1" ]
"$root/install.sh" >/dev/null
[ "$(ghostty_backup_count)" = "1" ]
grep -Fq '# local Ghostty override' "$XDG_CONFIG_HOME/ghostty/config.ghostty"

printf 'installer idempotence: ok\n'
