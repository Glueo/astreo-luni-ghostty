#!/usr/bin/env sh
set -u

config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
zshrc="${ZDOTDIR:-$HOME}/.zshrc"
zprofile="${ZDOTDIR:-$HOME}/.zprofile"
failures=0
warnings=0

ok() { printf 'OK    %s\n' "$1"; }
warn() { warnings=$((warnings + 1)); printf 'WARN  %s\n' "$1"; }
fail() { failures=$((failures + 1)); printf 'FAIL  %s\n' "$1"; }

printf 'Astreo / LUNI shell diagnosis\n\n'
printf 'SHELL=%s\n' "${SHELL:-<unset>}"
printf 'ZDOTDIR=%s\n' "${ZDOTDIR:-<unset>}"
printf 'zshrc=%s\n\n' "$zshrc"

if [ -r "$zprofile" ] && grep -Fq '# >>> Astreo / LUNI cwd guard >>>' "$zprofile"; then
  ok 'early working-directory guard is installed before Homebrew startup'
else
  warn 'early working-directory guard is missing from .zprofile'
fi

if command -v zsh >/dev/null 2>&1; then ok "zsh: $(command -v zsh)"; else fail 'zsh not found'; fi
if command -v starship >/dev/null 2>&1; then
  ok "starship: $(command -v starship)"
  starship --version 2>/dev/null | head -n 1
else
  fail 'starship not found'
fi

if [ -r "$config_home/starship.toml" ]; then
  ok "config: $config_home/starship.toml"
  if command -v starship >/dev/null 2>&1; then
    if STARSHIP_CONFIG="$config_home/starship.toml" STARSHIP_SHELL=zsh starship prompt >/dev/null 2>&1; then
      ok 'Starship config renders successfully'
    else
      fail 'Starship config failed to render; run STARSHIP_CONFIG=... starship prompt for details'
    fi
  fi
else
  fail "missing $config_home/starship.toml"
fi

if [ -r "$config_home/astreo-luni/luni-zsh.zsh" ]; then
  ok 'syntax profile installed'
  if command -v zsh >/dev/null 2>&1; then
    zsh -n "$config_home/astreo-luni/luni-zsh.zsh" >/dev/null 2>&1 && ok 'syntax profile parses in Zsh' || fail 'syntax profile has a Zsh parse error'
  fi
else
  fail 'syntax profile missing'
fi

if [ -r "$config_home/astreo-luni/luni-dashboard.zsh" ]; then
  ok 'fixed-dashboard bridge installed'
  if command -v zsh >/dev/null 2>&1; then
    zsh -n "$config_home/astreo-luni/luni-dashboard.zsh" >/dev/null 2>&1 && ok 'fixed-dashboard bridge parses in Zsh' || fail 'fixed-dashboard bridge has a Zsh parse error'
  fi
else
  warn 'fixed-dashboard bridge missing (only required for --fixed-dashboard)'
fi

if [ -x "$config_home/astreo-luni/luni-dashboard-refresh.zsh" ]; then
  ok 'Git focus-refresh helper installed'
  if command -v zsh >/dev/null 2>&1; then
    zsh -n "$config_home/astreo-luni/luni-dashboard-refresh.zsh" >/dev/null 2>&1 \
      && ok 'Git focus-refresh helper parses in Zsh' \
      || fail 'Git focus-refresh helper has a Zsh parse error'
  fi
elif [ -e "$config_home/astreo-luni/luni-dashboard-refresh.zsh" ]; then
  fail 'Git focus-refresh helper is not executable'
else
  warn 'Git focus-refresh helper missing (required for external repository changes)'
fi

if [ -x "$config_home/astreo-luni/luni-session-cleanup.sh" ]; then
  ok 'detached-workcell cleanup helper installed'
elif [ -e "$config_home/astreo-luni/luni-session-cleanup.sh" ]; then
  fail 'detached-workcell cleanup helper is not executable'
else
  warn 'detached-workcell cleanup helper missing (required after upgrading old sessions)'
fi

start_marker='# >>> Astreo / LUNI shell >>>'
end_marker='# <<< Astreo / LUNI shell <<<'
if [ -r "$zshrc" ]; then
  start_count=$(grep -Fxc "$start_marker" "$zshrc" 2>/dev/null || true)
  end_count=$(grep -Fxc "$end_marker" "$zshrc" 2>/dev/null || true)
  if [ "$start_count" -eq 1 ] && [ "$end_count" -eq 1 ]; then
    ok "single balanced managed block in $zshrc"
  else
    fail "managed marker counts are start=$start_count end=$end_count"
  fi

  # The final nonblank line must be the end marker so no later ZLE plugin can
  # override zsh-syntax-highlighting's hooks.
  last_nonblank=$(awk 'NF { line=$0 } END { print line }' "$zshrc")
  if [ "$last_nonblank" = "$end_marker" ]; then
    ok 'managed block is last in .zshrc'
  else
    warn 'managed block is not last; move it below later shell/plugin initialization'
  fi

  starship_lines=$(grep -Ec 'starship init zsh' "$zshrc" 2>/dev/null || true)
  if [ "$starship_lines" -eq 1 ]; then
    ok 'Starship initialization appears once'
  else
    warn "Starship initialization appears $starship_lines times"
  fi
else
  fail "$zshrc is unreadable"
fi

fixed_dashboard=0
if [ -r "$zshrc" ] && grep -Fq 'export LUNI_FIXED_DASHBOARD=1' "$zshrc"; then
  fixed_dashboard=1
  ok 'fixed-dashboard profile enabled'
fi

if [ "$fixed_dashboard" -eq 1 ]; then
  dashboard_conf="$config_home/astreo-luni/luni-dashboard.conf"
  if command -v tmux >/dev/null 2>&1; then
    ok "tmux: $(command -v tmux)"
    tmux -V 2>/dev/null
    if [ -r "$dashboard_conf" ]; then
      ok "dashboard config: $dashboard_conf"
      if grep -Fq 'set -g destroy-unattached on' "$dashboard_conf" \
        && grep -Fq 'set-hook -gu client-detached' "$dashboard_conf" \
        && grep -Fq 'set-hook -g pane-focus-in' "$dashboard_conf"; then
        ok 'dashboard uses native session cleanup and focus-driven Git refresh'
      elif grep -Fq 'kill-session' "$dashboard_conf"; then
        fail 'dashboard still contains manual detach-time session killing'
      else
        fail 'dashboard has no recognizable native session cleanup policy'
      fi
      check_socket="luni-diagnose-$$"
      check_log=$(mktemp "${TMPDIR:-/tmp}/luni-diagnose-tmux.XXXXXX")
      if { tmux -L "$check_socket" -f /dev/null new-session -d -s check \
        && tmux -L "$check_socket" set-option -t check destroy-unattached off \
        && tmux -L "$check_socket" source-file "$dashboard_conf"; } >"$check_log" 2>&1; then
        status_rows=$(tmux -L "$check_socket" show-options -gv status 2>/dev/null || true)
        status_position=$(tmux -L "$check_socket" show-options -gv status-position 2>/dev/null || true)
        destroy_unattached=$(tmux -L "$check_socket" show-options -gv destroy-unattached 2>/dev/null || true)
        if [ "$status_rows" = "4" ] && [ "$status_position" = "top" ] \
          && [ "$destroy_unattached" = "on" ]; then
          ok 'native tmux parse: four-row closed chamber with native cleanup'
        else
          fail "tmux loaded dashboard with status=$status_rows position=$status_position destroy-unattached=$destroy_unattached"
        fi
      elif grep -Fq 'Operation not permitted' "$check_log"; then
        warn 'sandbox denied the temporary tmux validation socket; installed config was not rejected'
      else
        fail 'tmux rejected the dashboard configuration'
        sed -n '1,40p' "$check_log"
      fi
      tmux -L "$check_socket" kill-server >/dev/null 2>&1 || true
      rm -f "$check_log"
    else
      fail "missing $dashboard_conf"
    fi

    if tmux -L astreo-luni has-session >/dev/null 2>&1; then
      session_report=$(tmux -L astreo-luni list-sessions -F '#{session_name} #{session_attached} #{t:session_created}' 2>/dev/null || true)
      session_total=$(printf '%s\n' "$session_report" | awk 'NF { count++ } END { print count+0 }')
      detached_total=$(printf '%s\n' "$session_report" | awk '$2 == 0 { count++ } END { print count+0 }')
      printf '%s\n' "$session_report" | sed 's/^/      session: /'
      ok "isolated server reports $session_total session(s)"
      if [ "$detached_total" -eq 0 ]; then
        ok 'no detached LUNI workcell sessions remain'
      else
        warn "$detached_total detached LUNI workcell session(s) remain; rerun install-shell.sh or the cleanup helper"
      fi
    else
      ok 'isolated LUNI server is not running; no orphan sessions exist'
    fi
  else
    fail 'tmux not found; fixed dashboard cannot start'
  fi

  case "${TMUX:-}" in
    */astreo-luni,*)
      ok 'current shell is inside the isolated LUNI dashboard'
      if [ "$(tmux display-message -p '#{pane_in_mode}' 2>/dev/null || printf 0)" = "1" ]; then
        warn 'current pane is in ARCHIVE/copy mode; press q or Esc to restore command input'
      else
        ok 'current pane accepts command input'
      fi
      ;;
    '') warn 'dashboard is enabled but this shell is not inside it; run exec zsh from Ghostty' ;;
    *) warn 'current shell is inside another tmux server, so LUNI correctly avoided nesting' ;;
  esac
fi

syntax_file=''
for candidate in \
  /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
  /usr/local/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
  /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
  /usr/local/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
 do
  if [ -r "$candidate" ]; then syntax_file=$candidate; break; fi
 done
if [ -n "$syntax_file" ]; then ok "zsh-syntax-highlighting: $syntax_file"; else fail 'zsh-syntax-highlighting not found'; fi

conda_bin=''
if command -v conda >/dev/null 2>&1; then
  conda_bin=$(command -v conda)
else
  for candidate in "$HOME/miniconda3/bin/conda" "$HOME/anaconda3/bin/conda" /opt/homebrew/Caskroom/miniconda/base/bin/conda; do
    if [ -x "$candidate" ]; then conda_bin=$candidate; break; fi
  done
fi
if [ -n "$conda_bin" ]; then
  conda_changeps1=$("$conda_bin" config --show changeps1 2>/dev/null | awk '/^changeps1:/ { print $2; exit }')
  conda_auto=$("$conda_bin" config --show auto_activate 2>/dev/null | awk '/^auto_activate:/ { print $2; exit }')
  case "$conda_changeps1" in
    False|false) ok 'Conda prompt prefix disabled; environments belong to LUNI RUNTIME' ;;
    *) warn "Conda changeps1=$conda_changeps1; run: conda config --set changeps1 false" ;;
  esac
  case "$conda_auto" in
    True|true) ok 'Conda base auto-activation is on; INSTRUMENT reports it as CONDA base with Python' ;;
    False|false) ok 'Conda base auto-activation is off' ;;
  esac
fi

printf '\nLive interactive check:\n'
if command -v zsh >/dev/null 2>&1; then
  if LUNI_DASHBOARD_NO_AUTOSTART=1 zsh -ic '
    print -r -- "STARSHIP_CONFIG=${STARSHIP_CONFIG:-<unset>}"
    if (( $+commands[starship] )); then print -r -- "starship=available"; else print -r -- "starship=missing"; fi
    if (( ${+functions[_zsh_highlight]} )); then print -r -- "syntax-highlighting=loaded"; else print -r -- "syntax-highlighting=not-loaded"; fi
    print -r -- "PROMPT=${PROMPT}"
  ' 2>/dev/null; then
    ok 'interactive Zsh startup completed'
  else
    fail 'interactive Zsh startup failed'
  fi
fi

printf '\nSummary: %s warning(s), %s failure(s).\n' "$warnings" "$failures"
if [ "$failures" -eq 0 ]; then
  printf 'Apply or refresh with: exec zsh\n'
fi
[ "$failures" -eq 0 ]
