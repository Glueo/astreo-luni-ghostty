#!/usr/bin/env sh
set -eu

src_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
astreo_home="$config_home/astreo-luni"
starship_dst="$config_home/starship.toml"
zshrc="${ZDOTDIR:-$HOME}/.zshrc"
zprofile="${ZDOTDIR:-$HOME}/.zprofile"
install_deps=0
keep_conda_prompt=0
prompt_profile="instrument"
prompt_selection_count=0

usage() {
  cat <<'USAGE'
Usage: ./install-shell.sh [options]

  --install-deps       On macOS, install required Homebrew dependencies. With
                       --fixed-dashboard this also installs tmux.
  --keep-conda-prompt  Do not change Conda's changeps1 setting.
  --fixed-dashboard    Pin a personalized four-row LUNI chamber at the top.
  --classic-prompt     Keep the full repeating research-workcell prompt.
  --compact-prompt     Install the reduced prompt instead of the research-workcell prompt.
  -h, --help           Show this help.
USAGE
}

for arg in "$@"; do
  case "$arg" in
    --install-deps) install_deps=1 ;;
    --keep-conda-prompt) keep_conda_prompt=1 ;;
    --fixed-dashboard) prompt_profile="fixed"; prompt_selection_count=$((prompt_selection_count + 1)) ;;
    --classic-prompt) prompt_profile="instrument"; prompt_selection_count=$((prompt_selection_count + 1)) ;;
    --compact-prompt) prompt_profile="compact"; prompt_selection_count=$((prompt_selection_count + 1)) ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Unknown option: %s\n' "$arg" >&2; usage >&2; exit 2 ;;
  esac
done

if [ "$prompt_selection_count" -gt 1 ]; then
  printf 'ERROR choose only one of --fixed-dashboard, --classic-prompt, or --compact-prompt.\n' >&2
  exit 2
fi

# Fail before touching user files or installing dependencies if the package is malformed.
if [ -x "$src_dir/self-check.sh" ]; then
  "$src_dir/self-check.sh" --static >/dev/null
fi

start_marker='# >>> Astreo / LUNI shell >>>'
end_marker='# <<< Astreo / LUNI shell <<<'
cwd_start_marker='# >>> Astreo / LUNI cwd guard >>>'
cwd_end_marker='# <<< Astreo / LUNI cwd guard <<<'
start_count=0
end_count=0
if [ -r "$zshrc" ]; then
  start_count=$(grep -Fxc "$start_marker" "$zshrc" 2>/dev/null || true)
  end_count=$(grep -Fxc "$end_marker" "$zshrc" 2>/dev/null || true)
fi

# An unmatched marker can make block-removal code consume unrelated user lines.
# Abort before dependency installation, backups, or config copies.
if [ "$start_count" -ne "$end_count" ] || [ "$start_count" -gt 1 ]; then
  printf 'ERROR unbalanced or duplicated Astreo / LUNI markers in %s.\n' "$zshrc" >&2
  printf '      No dependency or shell configuration was modified. Repair the marker block, then rerun.\n' >&2
  exit 1
fi

cwd_start_count=0
cwd_end_count=0
if [ -r "$zprofile" ]; then
  cwd_start_count=$(grep -Fxc "$cwd_start_marker" "$zprofile" 2>/dev/null || true)
  cwd_end_count=$(grep -Fxc "$cwd_end_marker" "$zprofile" 2>/dev/null || true)
fi
if [ "$cwd_start_count" -ne "$cwd_end_count" ] || [ "$cwd_start_count" -gt 1 ]; then
  printf 'ERROR unbalanced or duplicated Astreo / LUNI cwd guard markers in %s.\n' "$zprofile" >&2
  printf '      No dependency or shell configuration was modified. Repair the marker block, then rerun.\n' >&2
  exit 1
fi

if [ "$(uname -s)" != "Darwin" ]; then
  printf 'NOTE macOS dependency setup is unavailable on this platform; configuration files will still be installed.\n'
fi

if [ "$install_deps" -eq 1 ]; then
  if ! command -v brew >/dev/null 2>&1; then
    printf 'ERROR Homebrew is required for --install-deps but was not found.\n' >&2
    exit 1
  fi

  missing=''
  command -v starship >/dev/null 2>&1 || missing="$missing starship"

  zsh_syntax_prefix=$(brew --prefix zsh-syntax-highlighting 2>/dev/null || true)
  if [ -z "$zsh_syntax_prefix" ] || [ ! -r "$zsh_syntax_prefix/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]; then
    missing="$missing zsh-syntax-highlighting"
  fi

  if [ "$prompt_profile" = "fixed" ] && ! command -v tmux >/dev/null 2>&1; then
    missing="$missing tmux"
  fi

  if [ -n "$missing" ]; then
    # Package names are fixed constants assembled above, not user input.
    # shellcheck disable=SC2086
    brew install $missing
  fi
fi

mkdir -p "$config_home" "$astreo_home" "$(dirname "$zshrc")" "$(dirname "$zprofile")"

backup_file() {
  file=$1
  if [ -f "$file" ]; then
    stamp=$(date +%Y%m%d-%H%M%S)
    backup="$file.backup-$stamp"
    n=1
    while [ -e "$backup" ]; do
      backup="$file.backup-$stamp-$n"
      n=$((n + 1))
    done
    cp "$file" "$backup"
    printf 'Backup: %s\n' "$backup"
  fi
}

install_file_if_changed() {
  source_file=$1
  target_file=$2
  if [ -f "$target_file" ] && cmp -s "$source_file" "$target_file"; then
    return 0
  fi
  backup_file "$target_file"
  cp "$source_file" "$target_file"
}

replace_file_if_changed() {
  staged_file=$1
  target_file=$2
  if [ -f "$target_file" ] && cmp -s "$staged_file" "$target_file"; then
    rm -f "$staged_file"
    return 0
  fi
  backup_file "$target_file"
  mv "$staged_file" "$target_file"
}

case "$prompt_profile" in
  instrument) prompt_src="$src_dir/prompt/starship.toml" ;;
  compact) prompt_src="$src_dir/prompt/starship.compact.toml" ;;
  fixed) prompt_src="$src_dir/prompt/starship.fixed.toml" ;;
  *) printf 'ERROR internal prompt profile error.\n' >&2; exit 1 ;;
esac

# Ghostty can inherit the last pane directory into a new login shell. If that
# directory belonged to a deleted extraction folder, Homebrew's .zprofile line
# fails before .zshrc and the dashboard are reached. Put a minimal guard before
# the user's existing .zprofile content, while keeping it bounded and backed up.
profile_body=$(mktemp "${TMPDIR:-/tmp}/luni-zprofile-body.XXXXXX")
profile_new=$(mktemp "${TMPDIR:-/tmp}/luni-zprofile-new.XXXXXX")
trap 'rm -f "$profile_body" "$profile_new"' EXIT HUP INT TERM
if [ -r "$zprofile" ]; then
  awk '
    BEGIN { managed=0 }
    /^# >>> Astreo \/ LUNI cwd guard >>>$/ { managed=1; next }
    /^# <<< Astreo \/ LUNI cwd guard <<<$/{ managed=0; next }
    managed { next }
    { print }
  ' "$zprofile" > "$profile_body"
else
  : > "$profile_body"
fi
cat > "$profile_new" <<'EOF_CWD_GUARD'
# >>> Astreo / LUNI cwd guard >>>
# Recover before Homebrew/Conda initialization if Ghostty inherited a deleted
# or unreadable extraction directory.
if ! /bin/pwd -P >/dev/null 2>&1 || [[ ! -r . || ! -x . ]]; then
  builtin cd -- "$HOME" || return 1
fi
# <<< Astreo / LUNI cwd guard <<<
EOF_CWD_GUARD
cat "$profile_body" >> "$profile_new"
replace_file_if_changed "$profile_new" "$zprofile"
rm -f "$profile_body"
trap - EXIT HUP INT TERM
printf 'Installed early working-directory guard: %s\n' "$zprofile"

install_file_if_changed "$prompt_src" "$starship_dst"
cp "$src_dir/prompt/starship.toml" "$astreo_home/starship.classic.toml"
cp "$src_dir/shell/luni-zsh.zsh" "$astreo_home/luni-zsh.zsh"
cp "$src_dir/shell/luni-dashboard.zsh" "$astreo_home/luni-dashboard.zsh"
cp "$src_dir/shell/luni-dashboard-refresh.zsh" "$astreo_home/luni-dashboard-refresh.zsh"
cp "$src_dir/shell/luni-session-cleanup.sh" "$astreo_home/luni-session-cleanup.sh"
chmod +x "$astreo_home/luni-dashboard-refresh.zsh"
chmod +x "$astreo_home/luni-session-cleanup.sh"
cp "$src_dir/tmux/luni-dashboard.conf" "$astreo_home/luni-dashboard.conf"
printf 'Installed Starship profile (%s): %s\n' "$prompt_profile" "$starship_dst"
printf 'Installed Zsh syntax profile: %s\n' "$astreo_home/luni-zsh.zsh"
printf 'Installed fixed-dashboard layer: %s\n' "$astreo_home/luni-dashboard.conf"

# Reload an already-running isolated server from any shell. tmux only reads -f
# when a server first starts, so an explicit source is required for upgrades.
# The cleanup helper removes only detached legacy workcell-* sessions; attached
# terminals remain untouched.
if command -v tmux >/dev/null 2>&1 && tmux -L astreo-luni has-session >/dev/null 2>&1; then
  tmux -L astreo-luni set-environment -g LUNI_DASHBOARD_REFRESH \
    "$astreo_home/luni-dashboard-refresh.zsh"
  if tmux -L astreo-luni source-file "$astreo_home/luni-dashboard.conf" 2>/dev/null; then
    "$astreo_home/luni-session-cleanup.sh" astreo-luni
    printf 'Refreshed the running LUNI server and pruned detached legacy workcells.\n'
  else
    printf 'WARN could not refresh the running LUNI server; open a new Ghostty tab after installation.\n'
  fi
fi

case "${TMUX:-}" in
  */astreo-luni,*)
    if [ "$(tmux display-message -p '#{pane_in_mode}' 2>/dev/null || printf 0)" = "1" ]; then
      tmux send-keys -X cancel 2>/dev/null || true
      printf 'Restored the active LUNI workcell to input mode.\n'
    fi
    ;;
esac

tmp=$(mktemp "${TMPDIR:-/tmp}/luni-zshrc.XXXXXX")
trimmed=$(mktemp "${TMPDIR:-/tmp}/luni-zshrc-trim.XXXXXX")
trap 'rm -f "$tmp" "$trimmed"' EXIT HUP INT TERM

# Remove the previous managed block and the exact standalone Starship line used
# by releases before the managed block existed. The original file is backed up.
if [ -r "$zshrc" ]; then
  awk '
    BEGIN { managed=0 }
    /^# >>> Astreo \/ LUNI shell >>>$/ { managed=1; next }
    /^# <<< Astreo \/ LUNI shell <<<$/{ managed=0; next }
    managed { next }
    /^[[:space:]]*eval[[:space:]]+"\$\(starship init zsh\)"[[:space:]]*$/ { next }
    { print }
  ' "$zshrc" > "$tmp"
else
  : > "$tmp"
fi

# Keep this block last: zsh-syntax-highlighting installs ZLE hooks and should be
# initialized after Conda, completion frameworks, and other ZLE plugins. LUNI
# is intentionally scoped to Ghostty (or its isolated tmux server), so Terminal,
# IDE terminals, SSH, and other Zsh sessions retain their native shell setup.
awk '{ line[NR]=$0 } END { n=NR; while (n>0 && line[n] ~ /^[[:space:]]*$/) n--; for (i=1; i<=n; i++) print line[i] }' "$tmp" > "$trimmed"
if [ "$prompt_profile" = "fixed" ]; then
  cat >> "$trimmed" <<'EOF_BLOCK'

# >>> Astreo / LUNI shell >>>
# Conda/frameworks load first. LUNI owns the shell only inside Ghostty or the
# isolated LUNI tmux server; every other terminal keeps its original prompt.
typeset -g _LUNI_SHELL_ACTIVE=0
if [[ ${TERM_PROGRAM:-} == ghostty || ${TMUX:-} == */astreo-luni,* ]]; then
  _LUNI_SHELL_ACTIVE=1
fi
if (( _LUNI_SHELL_ACTIVE )); then
  export LUNI_FIXED_DASHBOARD=1
  typeset -g _LUNI_USE_FIXED_PROMPT=0
  if [[ ${LUNI_DASHBOARD_NO_AUTOSTART:-0} != 1 ]] && (( $+commands[tmux] )); then
    if [[ -n ${TMUX:-} ]]; then
      [[ ${TMUX:-} == */astreo-luni,* ]] && _LUNI_USE_FIXED_PROMPT=1
    else
      _LUNI_USE_FIXED_PROMPT=1
    fi
  fi
  if (( _LUNI_USE_FIXED_PROMPT )); then
    export STARSHIP_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/starship.toml"
  else
    export STARSHIP_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/astreo-luni/starship.classic.toml"
  fi
  unset _LUNI_USE_FIXED_PROMPT
  if (( $+commands[starship] )); then
    eval "$(starship init zsh)"
  fi
  source "${XDG_CONFIG_HOME:-$HOME/.config}/astreo-luni/luni-dashboard.zsh"
  source "${XDG_CONFIG_HOME:-$HOME/.config}/astreo-luni/luni-zsh.zsh"
else
  unset LUNI_FIXED_DASHBOARD
fi
unset _LUNI_SHELL_ACTIVE
# <<< Astreo / LUNI shell <<<
EOF_BLOCK
else
  cat >> "$trimmed" <<'EOF_BLOCK'

# >>> Astreo / LUNI shell >>>
# Classic/compact LUNI prompts are Ghostty profiles, not global Zsh skins.
if [[ ${TERM_PROGRAM:-} == ghostty || ${TMUX:-} == */astreo-luni,* ]]; then
  export STARSHIP_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/starship.toml"
  unset LUNI_FIXED_DASHBOARD
  if (( $+commands[starship] )); then
    eval "$(starship init zsh)"
  fi
  source "${XDG_CONFIG_HOME:-$HOME/.config}/astreo-luni/luni-zsh.zsh"
fi
# <<< Astreo / LUNI shell <<<
EOF_BLOCK
fi

replace_file_if_changed "$trimmed" "$zshrc"
rm -f "$tmp"
trap - EXIT HUP INT TERM

conda_bin=''
if command -v conda >/dev/null 2>&1; then
  conda_bin=$(command -v conda)
else
  for candidate in "$HOME/miniconda3/bin/conda" "$HOME/anaconda3/bin/conda" /opt/homebrew/Caskroom/miniconda/base/bin/conda; do
    if [ -x "$candidate" ]; then conda_bin=$candidate; break; fi
  done
fi

if [ "$keep_conda_prompt" -eq 0 ] && [ -n "$conda_bin" ]; then
  "$conda_bin" config --set changeps1 false >/dev/null 2>&1 || true
  printf 'Conda PS1 mutation disabled; Starship will display the environment.\n'
fi

printf '\nShell setup written to: %s\n' "$zshrc"

if ! command -v starship >/dev/null 2>&1; then
  printf '\nWARN Starship is not installed yet. On macOS run:\n  brew install starship\n'
fi

syntax_found=0
for candidate in \
  /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
  /usr/local/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
  /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
  /usr/local/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
 do
  if [ -r "$candidate" ]; then syntax_found=1; break; fi
 done
if [ "$syntax_found" -eq 0 ]; then
  printf '\nWARN zsh-syntax-highlighting is not installed yet. On macOS run:\n  brew install zsh-syntax-highlighting\n'
fi

if [ "$prompt_profile" = "fixed" ] && ! command -v tmux >/dev/null 2>&1; then
  printf '\nWARN tmux is required for the fixed dashboard. On macOS run:\n  brew install tmux\n'
fi

# Shell and Ghostty are intentionally separate installers. Detect the specific
# 2.4.1 palette entry so a shell-only upgrade cannot leave a reload error hidden.
installed_ghostty_workflow="$config_home/ghostty/astreo-luni/profiles/workflow.ghostty"
if [ -r "$installed_ghostty_workflow" ] && grep -Fq 'LUNI // Export Session Log' "$installed_ghostty_workflow"; then
  printf '\nWARN the active Ghostty layer still contains the invalid 2.4.1 Export Session Log palette entry.\n'
  printf '     Update it from this same package with:\n  ./install.sh\n'
fi

printf '\nApply now with:\n  exec zsh\n'
printf 'Then verify with:\n  ./diagnose-shell.sh\n'
