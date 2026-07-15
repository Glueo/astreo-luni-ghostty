#!/usr/bin/env sh
set -eu

src_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
dst_dir="$config_home/ghostty"

# Validate the package before touching the active Ghostty configuration.
"$src_dir/self-check.sh" --static >/dev/null

case "$(uname -s)" in
  Darwin) entry="entry.macos.ghostty" ;;
  Linux)  entry="entry.linux.ghostty" ;;
  *)      entry="entry.universal.ghostty" ;;
esac

# Ghostty still accepts the legacy `config` filename and loads it after
# `config.ghostty`. Manage the later file when it already exists so a legacy
# file cannot silently override the newly installed profile.
if [ -e "$dst_dir/config" ]; then
  active_config="$dst_dir/config"
else
  active_config="$dst_dir/config.ghostty"
fi

start_marker='# >>> Astreo / LUNI Ghostty >>>'
end_marker='# <<< Astreo / LUNI Ghostty <<<'
start_count=0
end_count=0
if [ -r "$active_config" ]; then
  start_count=$(grep -Fxc "$start_marker" "$active_config" 2>/dev/null || true)
  end_count=$(grep -Fxc "$end_marker" "$active_config" 2>/dev/null || true)
fi
if [ "$start_count" -ne "$end_count" ] || [ "$start_count" -gt 1 ]; then
  printf 'ERROR unbalanced or duplicated Astreo / LUNI markers in %s.\n' "$active_config" >&2
  printf '      No Ghostty file was modified. Repair the marker block, then rerun.\n' >&2
  exit 1
fi

mkdir -p "$dst_dir" "$dst_dir/themes" "$dst_dir/astreo-backups"

# Build the active config without destroying unrelated user settings. Besides
# the current managed block, remove exact direct includes used by pre-2.4
# Astreo packages so migrations do not leave broken `profiles/...` references.
config_tmp=$(mktemp "${TMPDIR:-/tmp}/luni-ghostty-config.XXXXXX")
trimmed=$(mktemp "${TMPDIR:-/tmp}/luni-ghostty-trim.XXXXXX")
pkg_tmp="$dst_dir/.astreo-luni.tmp.$$"
trap 'rm -f "$config_tmp" "$trimmed"; rm -rf "$pkg_tmp"' EXIT HUP INT TERM

if [ -r "$active_config" ]; then
  awk '
    BEGIN { managed=0 }
    /^# >>> Astreo \/ LUNI Ghostty >>>$/ { managed=1; next }
    /^# <<< Astreo \/ LUNI Ghostty <<<$/{ managed=0; next }
    managed { next }
    /^[[:space:]]*config-file[[:space:]]*=[[:space:]]*(profiles|astreo-luni\/profiles)\/(common|workflow|keybinds|keybinds-macos|keybinds-linux|macos|linux)\.ghostty[[:space:]]*$/ { next }
    { print }
  ' "$active_config" > "$config_tmp"
else
  : > "$config_tmp"
fi

awk '{ line[NR]=$0 } END { n=NR; while (n>0 && line[n] ~ /^[[:space:]]*$/) n--; for (i=1; i<=n; i++) print line[i] }' "$config_tmp" > "$trimmed"
cat >> "$trimmed" <<EOF_BLOCK

$start_marker
# Installed as a namespaced layer so unrelated profiles/assets remain untouched.
config-file = astreo-luni/$entry
# Optional machine-local overrides loaded after the profile.
config-file = ?astreo-luni.local.ghostty
$end_marker
EOF_BLOCK

# Stage the namespaced package before swapping it into place.
mkdir -p "$pkg_tmp"
cp -R "$src_dir/astreo-luni/profiles" "$pkg_tmp/"
cp -R "$src_dir/astreo-luni/assets" "$pkg_tmp/"
cp -R "$src_dir/astreo-luni/optional" "$pkg_tmp/"
cp "$src_dir/astreo-luni/entry.universal.ghostty" "$pkg_tmp/"
cp "$src_dir/astreo-luni/entry.macos.ghostty" "$pkg_tmp/"
cp "$src_dir/astreo-luni/entry.linux.ghostty" "$pkg_tmp/"

config_changed=1
package_changed=1
dark_changed=1
light_changed=1
[ -f "$active_config" ] && cmp -s "$trimmed" "$active_config" && config_changed=0
[ -d "$dst_dir/astreo-luni" ] && diff -qr "$pkg_tmp" "$dst_dir/astreo-luni" >/dev/null 2>&1 && package_changed=0
[ -f "$dst_dir/themes/Astreo LUNI Dark" ] && cmp -s "$src_dir/themes/Astreo LUNI Dark" "$dst_dir/themes/Astreo LUNI Dark" && dark_changed=0
[ -f "$dst_dir/themes/Astreo LUNI Light" ] && cmp -s "$src_dir/themes/Astreo LUNI Light" "$dst_dir/themes/Astreo LUNI Light" && light_changed=0

if [ "$config_changed" -eq 1 ] || [ "$package_changed" -eq 1 ] \
  || [ "$dark_changed" -eq 1 ] || [ "$light_changed" -eq 1 ]
then
  stamp=$(date +%Y%m%d-%H%M%S)
  backup_dir="$dst_dir/astreo-backups/$stamp"
  n=1
  while [ -e "$backup_dir" ]; do
    backup_dir="$dst_dir/astreo-backups/$stamp-$n"
    n=$((n + 1))
  done
  need_backup=0
  for item in "$active_config" "$dst_dir/astreo-luni" \
    "$dst_dir/themes/Astreo LUNI Dark" "$dst_dir/themes/Astreo LUNI Light"
  do
    [ -e "$item" ] && need_backup=1
  done
  if [ "$need_backup" -eq 1 ]; then
    mkdir -p "$backup_dir"
    [ -e "$active_config" ] && cp -R "$active_config" "$backup_dir/"
    [ -e "$dst_dir/astreo-luni" ] && cp -R "$dst_dir/astreo-luni" "$backup_dir/"
    [ -e "$dst_dir/themes/Astreo LUNI Dark" ] && cp "$dst_dir/themes/Astreo LUNI Dark" "$backup_dir/"
    [ -e "$dst_dir/themes/Astreo LUNI Light" ] && cp "$dst_dir/themes/Astreo LUNI Light" "$backup_dir/"
    printf 'Backup: %s\n' "$backup_dir"
  fi
fi

if [ "$package_changed" -eq 1 ]; then
  rm -rf "$dst_dir/astreo-luni"
  mv "$pkg_tmp" "$dst_dir/astreo-luni"
else
  rm -rf "$pkg_tmp"
fi
[ "$dark_changed" -eq 0 ] || cp "$src_dir/themes/Astreo LUNI Dark" "$dst_dir/themes/Astreo LUNI Dark"
[ "$light_changed" -eq 0 ] || cp "$src_dir/themes/Astreo LUNI Light" "$dst_dir/themes/Astreo LUNI Light"
if [ "$config_changed" -eq 1 ]; then
  mv "$trimmed" "$active_config"
else
  rm -f "$trimmed"
fi
rm -f "$config_tmp"
trap - EXIT HUP INT TERM

printf 'Installed Astreo / LUNI Ghostty profile: %s\n' "$entry"
printf 'Active config: %s\n' "$active_config"
printf 'Package layer: %s\n' "$dst_dir/astreo-luni"
printf 'Reload Ghostty or restart it if platform-level options do not update.\n'
printf 'Fixed LUNI dashboard and command syntax: run ./install-shell.sh --fixed-dashboard --install-deps on macOS.\n'
printf 'Post-install validation: run ./self-check.sh and ./diagnose-shell.sh.\n'

if [ "$(uname -s)" = "Darwin" ]; then
  app_support="$HOME/Library/Application Support/com.mitchellh.ghostty"
  if [ -e "$app_support/config.ghostty" ] || [ -e "$app_support/config" ]; then
    printf '\nWARN A macOS Application Support Ghostty config also exists and is loaded after XDG config.\n'
    printf '     Review it if any colors or UI settings appear to override this profile:\n     %s\n' "$app_support"
  fi
fi
