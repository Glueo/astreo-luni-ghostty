# Astreo / LUNI fixed dashboard bridge · 2.5.4
# Loaded by the managed ~/.zshrc block only when --fixed-dashboard is selected.

[[ -o interactive ]] || return 0
[[ ${LUNI_FIXED_DASHBOARD:-0} == 1 ]] || return 0

typeset -g _LUNI_DASHBOARD_HOME="${XDG_CONFIG_HOME:-$HOME/.config}/astreo-luni"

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
    export LUNI_DASHBOARD_CONFIG="$_LUNI_DASHBOARD_HOME/luni-dashboard.conf"
    exec tmux -L astreo-luni \
      -f "$LUNI_DASHBOARD_CONFIG" \
      new-session -s "workcell-$_luni_tty_id-$$" -c "$PWD"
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
    _luni_dashboard_set @luni_vcs_branch 'STANDBY'
    _luni_dashboard_set @luni_vcs_operation ''
    _luni_dashboard_set @luni_vcs_state ''
    REPLY="$PWD"
    return 0
  fi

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
  REPLY="$root"
}

_luni_dashboard_runtime() {
  local project_root="$1" runtime_base='ZSH' runtime_env='' runtime_tools='' runtime_head=''
  local version='' python_cmd=''
  local -a tools

  [[ -n ${SSH_CONNECTION:-} ]] && runtime_base="ZSH · SSH ${HOST%%.*}"

  if [[ -n ${CONDA_DEFAULT_ENV:-} && ${CONDA_DEFAULT_ENV} != base ]]; then
    runtime_env="ENV ${CONDA_DEFAULT_ENV}"
  elif [[ -n ${VIRTUAL_ENV:-} ]]; then
    runtime_env="VENV ${VIRTUAL_ENV:t}"
  elif [[ -n ${DIRENV_FILE:-} ]]; then
    runtime_env='ENVRC LOADED'
  fi

  if [[ -n ${CONDA_DEFAULT_ENV:-} || -n ${VIRTUAL_ENV:-} \
        || -e "$project_root/pyproject.toml" || -e "$project_root/requirements.txt" \
        || -e "$project_root/setup.py" || -e "$project_root/.python-version" ]]; then
    if (( $+commands[python] )); then python_cmd="$commands[python]"
    elif (( $+commands[python3] )); then python_cmd="$commands[python3]"
    fi
    if [[ -n $python_cmd ]]; then
      version=$("$python_cmd" -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}.{sys.version_info.micro}")' 2>/dev/null) || version=''
      [[ -n $version ]] && tools+=("PY $version")
    fi
  fi

  if [[ -e "$project_root/package.json" ]] && (( $+commands[node] )); then
    version=$(command node --version 2>/dev/null) || version=''
    version=${version#v}
    [[ -n $version ]] && tools+=("NODE $version")
  fi
  if [[ -e "$project_root/Cargo.toml" ]] && (( $+commands[rustc] )); then
    version=$(command rustc --version 2>/dev/null) || version=''
    version=${${version#rustc }%% *}
    [[ -n $version ]] && tools+=("RS $version")
  fi
  if [[ -e "$project_root/go.mod" ]] && (( $+commands[go] )); then
    version=$(command go version 2>/dev/null) || version=''
    version=${${version#* go}%% *}
    [[ -n $version ]] && tools+=("GO $version")
  fi

  (( ${#tools} )) && runtime_tools="${(j:  ·  :)tools}"
  runtime_head="$runtime_base"
  [[ -n $runtime_env ]] && runtime_head="$runtime_head · $runtime_env"
  (( ${#runtime_head} > 28 )) && runtime_head="${runtime_head[1,27]}…"
  _luni_dashboard_set @luni_runtime_base "$runtime_base"
  _luni_dashboard_set @luni_runtime_env "$runtime_env"
  _luni_dashboard_set @luni_runtime_head "$runtime_head"
  _luni_dashboard_set @luni_runtime_tools "$runtime_tools"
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
  _luni_dashboard_runtime "$project_root"

  code=${STARSHIP_CMD_STATUS:-0}
  if (( code == 0 )); then
    _luni_dashboard_set @luni_fault ''
  else
    _luni_dashboard_set @luni_fault "$code"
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
