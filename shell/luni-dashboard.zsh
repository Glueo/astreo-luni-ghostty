# Astreo / LUNI fixed dashboard bridge · 2.7.0
# Loaded by the managed ~/.zshrc block only when --fixed-dashboard is selected.

[[ -o interactive ]] || return 0
[[ ${LUNI_FIXED_DASHBOARD:-0} == 1 ]] || return 0

typeset -g _LUNI_DASHBOARD_HOME="${XDG_CONFIG_HOME:-$HOME/.config}/astreo-luni"
typeset -g _LUNI_RUNTIME_CACHE_KEY=''
typeset -g _LUNI_RUNTIME_CACHE_TOOLS=''
typeset -g _LUNI_PROJECT_IS_GIT=0

# Start a private dashboard layer for top-level Ghostty shells. A distinct tmux
# socket prevents this profile from reading or changing the user's normal tmux
# server/configuration. Commands passed with `zsh -c` never auto-start it.
if [[ -z ${TMUX:-} && ${TERM_PROGRAM:-} == ghostty && -t 0 && -t 1 \
      && -z ${ZSH_EXECUTION_STRING:-} && ${LUNI_DASHBOARD_NO_AUTOSTART:-0} != 1 ]]; then
  if (( $+commands[tmux] )); then
    # Ghostty can inherit a directory that was removed after a package install.
    # Recover before passing it to tmux; the installer also places the same
    # check before Homebrew initialization in .zprofile.
    if ! /bin/pwd -P >/dev/null 2>&1 || [[ ! -r . || ! -x . ]]; then
      builtin cd -q -- "$HOME" || return 1
    fi
    typeset _luni_tty_id="${TTY:t}"
    [[ -n $_luni_tty_id ]] || _luni_tty_id="tty"
    _luni_tty_id="${_luni_tty_id//[^A-Za-z0-9_-]/-}"
    typeset _luni_session="workcell-${_luni_tty_id}-$$-${RANDOM}"
    export LUNI_DASHBOARD_CONFIG="$_LUNI_DASHBOARD_HOME/luni-dashboard.conf"
    if [[ -x "$_LUNI_DASHBOARD_HOME/luni-session-cleanup.sh" ]]; then
      command "$_LUNI_DASHBOARD_HOME/luni-session-cleanup.sh" astreo-luni
    fi
    # -f is only read when a tmux server first starts. Use an explicit command
    # queue so every new Ghostty workcell reloads the current configuration,
    # even when another LUNI session already owns the isolated socket.
    exec tmux -L astreo-luni -f /dev/null \
      start-server \; \
      source-file "$LUNI_DASHBOARD_CONFIG" \; \
      new-session -s "$_luni_session" -c "$PWD"
  fi
fi

# The remainder only runs in panes owned by the isolated LUNI server.
[[ -n ${TMUX:-} && -n ${TMUX_PANE:-} ]] || return 0
[[ ${TMUX%%,*} == */astreo-luni ]] || return 0

autoload -Uz add-zsh-hook

_luni_dashboard_clean() {
  local value="$1"
  value=${value//$'\n'/ }
  value=${value//$'\r'/ }
  value=${value//\#/·}
  value=${value//\[/\(}
  value=${value//\]/\)}
  REPLY="${value[1,160]}"
}

_luni_dashboard_set() {
  local key="$1" value="$2"
  _luni_dashboard_clean "$value"
  command tmux set-option -p -q -t "$TMUX_PANE" "$key" "$REPLY" 2>/dev/null
}

_luni_dashboard_git() {
  local root='' git_dir='' branch='' operation='' state=''
  local status_output='' header='' line='' xy='' x='' y=''
  local staged=0 modified=0 untracked=0 deleted=0 renamed=0 conflicted=0
  local ahead=0 behind=0
  local -a lines state_parts match mbegin mend

  root=$(command git -C "$PWD" rev-parse --show-toplevel 2>/dev/null) || root=''
  if [[ -z $root ]]; then
    _LUNI_PROJECT_IS_GIT=0
    _luni_dashboard_set @luni_vcs_branch 'STANDBY'
    _luni_dashboard_set @luni_vcs_operation ''
    _luni_dashboard_set @luni_vcs_state ''
    _luni_dashboard_set @luni_signal 'standby'
    REPLY="$PWD"
    return 0
  fi

  _LUNI_PROJECT_IS_GIT=1
  REPLY="$root"
  branch=$(command git -C "$PWD" symbolic-ref --quiet --short HEAD 2>/dev/null) || branch=''
  if [[ -n $branch ]]; then
    branch="BRANCH $branch"
  else
    branch=$(command git -C "$PWD" rev-parse --short=8 HEAD 2>/dev/null) || branch='UNKNOWN'
    branch="DETACHED $branch"
  fi

  git_dir=$(command git -C "$PWD" rev-parse --absolute-git-dir 2>/dev/null) || git_dir=''
  if [[ -n $git_dir ]]; then
    if [[ -d "$git_dir/rebase-merge" || -d "$git_dir/rebase-apply" ]]; then
      operation='REBASING'
    elif [[ -f "$git_dir/MERGE_HEAD" ]]; then
      operation='MERGING'
    elif [[ -f "$git_dir/CHERRY_PICK_HEAD" ]]; then
      operation='CHERRY-PICK'
    elif [[ -f "$git_dir/REVERT_HEAD" ]]; then
      operation='REVERTING'
    elif [[ -f "$git_dir/BISECT_LOG" ]]; then
      operation='BISECTING'
    fi
  fi

  status_output=$(command git -C "$PWD" status --porcelain=v1 --branch --untracked-files=normal 2>/dev/null) || status_output=''
  lines=("${(@f)status_output}")
  (( ${#lines} )) && header="${lines[1]}"

  if [[ $header =~ 'ahead ([0-9]+)' ]]; then ahead=${match[1]}; fi
  if [[ $header =~ 'behind ([0-9]+)' ]]; then behind=${match[1]}; fi

  for line in "${lines[@]:1}"; do
    [[ ${#line} -ge 2 ]] || continue
    xy="${line[1,2]}"
    if [[ $xy == '??' ]]; then
      (( untracked++ ))
      continue
    fi
    case "$xy" in
      DD|AU|UD|UA|DU|AA|UU) (( conflicted++ )) ;;
    esac
    x="${line[1]}"
    y="${line[2]}"
    [[ $x != ' ' && $x != '?' ]] && (( staged++ ))
    [[ $y != ' ' ]] && (( modified++ ))
    [[ $x == 'D' || $y == 'D' ]] && (( deleted++ ))
    [[ $x == 'R' || $y == 'R' ]] && (( renamed++ ))
  done

  (( staged ))     && state_parts+=("+$staged")
  (( modified ))   && state_parts+=("~$modified")
  (( untracked ))  && state_parts+=("?$untracked")
  (( deleted ))    && state_parts+=("-$deleted")
  (( renamed ))    && state_parts+=("»$renamed")
  (( conflicted )) && state_parts+=("!$conflicted")
  (( ahead ))      && state_parts+=("↑$ahead")
  (( behind ))     && state_parts+=("↓$behind")
  (( ${#state_parts} )) && state="${(j: :)state_parts}"

  _luni_dashboard_set @luni_vcs_branch "$branch"
  _luni_dashboard_set @luni_vcs_operation "$operation"
  _luni_dashboard_set @luni_vcs_state "$state"
  if (( conflicted )); then
    _luni_dashboard_set @luni_signal 'conflict'
  elif [[ -n $operation ]]; then
    _luni_dashboard_set @luni_signal 'operation'
  elif [[ -n $state ]]; then
    _luni_dashboard_set @luni_signal 'changed'
  else
    _luni_dashboard_set @luni_signal 'clean'
  fi
  REPLY="$root"
}

_luni_dashboard_short_path() {
  local prefix="$1" anchor="$2" separator="$3" leaf="$4" limit=32
  local fixed=0 available=0 leaf_budget=0 anchor_budget=0

  if [[ -z $leaf ]]; then
    available=$(( limit - ${#prefix} ))
    if (( ${#anchor} > available )); then
      anchor="${anchor[1,$(( available - 1 ))]}…"
    fi
    REPLY="$prefix$anchor"
    return 0
  fi

  fixed=$(( ${#prefix} + ${#separator} ))
  available=$(( limit - fixed ))
  leaf_budget=${#leaf}
  (( leaf_budget > 12 )) && leaf_budget=12
  anchor_budget=$(( available - leaf_budget ))
  if (( anchor_budget < 6 )); then
    anchor_budget=6
    leaf_budget=$(( available - anchor_budget ))
  fi
  if (( ${#anchor} > anchor_budget )); then
    anchor="${anchor[1,$(( anchor_budget - 1 ))]}…"
  fi
  if (( ${#leaf} > leaf_budget )); then
    leaf="…${leaf[-$(( leaf_budget - 1 )),-1]}"
  fi
  REPLY="$prefix$anchor$separator$leaf"
}

_luni_dashboard_location() {
  local workcell="$1" project_root="$2"
  local relative='' medium='' short='' prefix='' anchor='' leaf='' separator='/'
  local physical_pwd="${PWD:A}" physical_home="${HOME:A}"

  if (( _LUNI_PROJECT_IS_GIT )); then
    relative="${physical_pwd#$project_root}"
    if [[ $project_root == $physical_home ]]; then
      medium="~${relative}"
      if [[ -n $relative ]]; then
        _luni_dashboard_short_path '~/…/' "${PWD:h:t}" '/' "${PWD:t}"
        short="$REPLY"
      else
        short='~'
      fi
    elif [[ $project_root == "$physical_home/"* ]]; then
      medium="~/…/${project_root:t}${relative}"
      prefix='~/…/'
    else
      medium="/…/${project_root:t}${relative}"
      prefix='/…/'
    fi
    if [[ -n $prefix ]]; then
      anchor="${project_root:t}"
      if [[ -z $relative ]]; then
        _luni_dashboard_short_path "$prefix" "$anchor" '' ''
      else
        leaf="${PWD:t}"
        [[ ${physical_pwd:h} == $project_root ]] || separator='/…/'
        _luni_dashboard_short_path "$prefix" "$anchor" "$separator" "$leaf"
      fi
      short="$REPLY"
    fi
  else
    medium="$workcell"
    if [[ $PWD == $HOME ]]; then
      short='~'
    elif [[ $PWD == "$HOME/"* ]]; then
      _luni_dashboard_short_path '~/…/' "${PWD:h:t}" '/' "${PWD:t}"
      short="$REPLY"
    else
      _luni_dashboard_short_path '/…/' "${PWD:h:t}" '/' "${PWD:t}"
      short="$REPLY"
    fi
  fi

  _luni_dashboard_set @luni_loc_full "$workcell"
  _luni_dashboard_set @luni_loc_medium "$medium"
  _luni_dashboard_set @luni_loc_short "$short"
}

_luni_dashboard_runtime() {
  local project_root="$1" runtime_base='ZSH' runtime_env='' runtime_env_short='' runtime_tools='' runtime_head=''
  local runtime_context='' runtime_context_short=''
  local version='' python_cmd='' cache_key='' project_markers=''
  local -a tools

  [[ -n ${SSH_CONNECTION:-} ]] && runtime_base="ZSH · SSH ${HOST%%.*}"

  if [[ -n ${CONDA_DEFAULT_ENV:-} ]]; then
    runtime_env="CONDA ${CONDA_DEFAULT_ENV}"
    runtime_env_short="${CONDA_DEFAULT_ENV}"
    (( ${#runtime_env_short} > 8 )) && runtime_env_short="${runtime_env_short[1,7]}…"
    runtime_env_short="CONDA $runtime_env_short"
  elif [[ -n ${VIRTUAL_ENV:-} ]]; then
    runtime_env="VENV ${VIRTUAL_ENV:t}"
    runtime_env_short="${VIRTUAL_ENV:t}"
    (( ${#runtime_env_short} > 8 )) && runtime_env_short="${runtime_env_short[1,7]}…"
    runtime_env_short="VENV $runtime_env_short"
  elif [[ -n ${DIRENV_FILE:-} ]]; then
    runtime_env='ENVRC LOADED'
    runtime_env_short="$runtime_env"
  fi

  if (( $+commands[python] )); then python_cmd="$commands[python]"
  elif (( $+commands[python3] )); then python_cmd="$commands[python3]"
  fi
  [[ -e "$project_root/pyproject.toml" ]] && project_markers="${project_markers}p"
  [[ -e "$project_root/requirements.txt" ]] && project_markers="${project_markers}q"
  [[ -e "$project_root/setup.py" ]] && project_markers="${project_markers}s"
  [[ -e "$project_root/.python-version" ]] && project_markers="${project_markers}v"
  [[ -e "$project_root/package.json" ]] && project_markers="${project_markers}n"
  [[ -e "$project_root/Cargo.toml" ]] && project_markers="${project_markers}r"
  [[ -e "$project_root/go.mod" ]] && project_markers="${project_markers}g"
  cache_key="$project_root|$project_markers|${CONDA_DEFAULT_ENV:-}|${VIRTUAL_ENV:-}|${DIRENV_FILE:-}|$python_cmd|${commands[node]:-}|${commands[rustc]:-}|${commands[go]:-}"
  if [[ $cache_key == $_LUNI_RUNTIME_CACHE_KEY ]]; then
    runtime_tools="$_LUNI_RUNTIME_CACHE_TOOLS"
  else
    if [[ -n ${CONDA_DEFAULT_ENV:-} || -n ${VIRTUAL_ENV:-} \
          || $project_markers == *[pqsv]* ]]; then
      if [[ -n $python_cmd ]]; then
        version=$("$python_cmd" -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}.{sys.version_info.micro}")' 2>/dev/null) || version=''
        [[ -n $version ]] && tools+=("PY $version")
      fi
    fi

    if [[ $project_markers == *n* ]] && (( $+commands[node] )); then
      version=$(command node --version 2>/dev/null) || version=''
      version=${version#v}
      [[ -n $version ]] && tools+=("NODE $version")
    fi
    if [[ $project_markers == *r* ]] && (( $+commands[rustc] )); then
      version=$(command rustc --version 2>/dev/null) || version=''
      version=${${version#rustc }%% *}
      [[ -n $version ]] && tools+=("RS $version")
    fi
    if [[ $project_markers == *g* ]] && (( $+commands[go] )); then
      version=$(command go version 2>/dev/null) || version=''
      version=${${version#* go}%% *}
      [[ -n $version ]] && tools+=("GO $version")
    fi

    (( ${#tools} )) && runtime_tools="${(j:  ·  :)tools}"
    _LUNI_RUNTIME_CACHE_KEY="$cache_key"
    _LUNI_RUNTIME_CACHE_TOOLS="$runtime_tools"
  fi
  runtime_head="$runtime_base"
  [[ -n $runtime_env ]] && runtime_head="$runtime_head · $runtime_env"
  (( ${#runtime_head} > 28 )) && runtime_head="${runtime_head[1,27]}…"
  if [[ -n $runtime_env && -n $runtime_tools ]]; then
    runtime_context="$runtime_env · $runtime_tools"
    if [[ $runtime_env == CONDA\ * && $runtime_tools == PY\ * ]]; then
      runtime_context_short="$runtime_env_short · ${runtime_tools%% · *}"
    else
      runtime_context_short="$runtime_env_short"
    fi
  elif [[ -n $runtime_env ]]; then
    runtime_context="$runtime_env"
    runtime_context_short="$runtime_env_short"
  elif [[ -n $runtime_tools ]]; then
    runtime_context="TOOLS $runtime_tools"
    runtime_context_short="$runtime_tools"
  else
    runtime_context='LOCAL INSTRUMENT'
    runtime_context_short='LOCAL'
  fi
  _luni_dashboard_set @luni_runtime_base "$runtime_base"
  _luni_dashboard_set @luni_runtime_env "$runtime_env"
  _luni_dashboard_set @luni_runtime_head "$runtime_head"
  _luni_dashboard_set @luni_runtime_tools "$runtime_tools"
  _luni_dashboard_set @luni_context_full "$runtime_context"
  _luni_dashboard_set @luni_context_short "$runtime_context_short"
}

_luni_dashboard_update() {
  local workcell='' project_root='' code=0 duration=0 duration_text=''

  if [[ $PWD == $HOME ]]; then
    workcell='~'
  elif [[ $PWD == "$HOME/"* ]]; then
    workcell="~/${PWD#$HOME/}"
  else
    workcell="$PWD"
  fi
  _luni_dashboard_set @luni_workcell "$workcell"

  _luni_dashboard_git
  project_root="$REPLY"
  _luni_dashboard_location "$workcell" "$project_root"
  _luni_dashboard_runtime "$project_root"

  code=${STARSHIP_CMD_STATUS:-0}
  _luni_dashboard_set @luni_status "$code"
  if (( code == 0 )); then
    _luni_dashboard_set @luni_exit ''
  else
    _luni_dashboard_set @luni_exit "$code"
  fi

  duration=${STARSHIP_DURATION:-0}
  if (( duration >= 1200 )); then
    if (( duration < 10000 )); then
      duration_text="ΔT $(( duration / 1000 )).$(( (duration % 1000) / 100 ))s"
    else
      duration_text="ΔT $(( duration / 1000 ))s"
    fi
  fi
  _luni_dashboard_set @luni_duration "$duration_text"
  command tmux refresh-client -S 2>/dev/null || true
}

# tmux owns the history while fixed mode is active, so export the complete pane
# history explicitly instead of relying on Ghostty's outer scrollback buffer.
luni-log() {
  local log_dir="${TMPDIR:-/tmp}" log_file=''
  log_file="${log_dir%/}/luni-session-$(date +%Y%m%d-%H%M%S).log"
  if command tmux capture-pane -p -S - -t "$TMUX_PANE" >| "$log_file"; then
    if (( $+commands[open] )); then
      command open -t "$log_file"
    else
      print -r -- "$log_file"
    fi
  else
    print -u2 -r -- 'LUNI: session log export failed.'
    return 1
  fi
}

# Re-sourcing the file is idempotent, including after framework reloads.
add-zsh-hook -d precmd _luni_dashboard_update 2>/dev/null
add-zsh-hook precmd _luni_dashboard_update
_luni_dashboard_update
