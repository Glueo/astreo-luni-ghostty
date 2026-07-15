#!/usr/bin/env zsh
# Astreo / LUNI focus refresh helper · 2.7.1
# Refresh only the Git-backed pane options when a LUNI tmux pane gains focus.
# Prompt-owned telemetry remains in luni-dashboard.zsh; this helper covers
# repository changes made by another pane, an editor, or an external process.

set -u

pane="${1:-}"
workdir="${2:-}"
[[ $pane == %<-> && -n $workdir && -d $workdir ]] || exit 0
[[ -n ${TMUX:-} ]] || exit 0

clean_value() {
  local value="$1"
  value=${value//$'\n'/ }
  value=${value//$'\r'/ }
  value=${value//\#/·}
  value=${value//\[/\(}
  value=${value//\]/\)}
  REPLY="${value[1,160]}"
}

write_state() {
  local branch="$1" operation="$2" state="$3" signal="$4"
  clean_value "$branch"; branch="$REPLY"
  clean_value "$operation"; operation="$REPLY"
  clean_value "$state"; state="$REPLY"
  clean_value "$signal"; signal="$REPLY"
  command tmux \
    set-option -p -q -t "$pane" @luni_vcs_branch "$branch" \; \
    set-option -p -q -t "$pane" @luni_vcs_operation "$operation" \; \
    set-option -p -q -t "$pane" @luni_vcs_state "$state" \; \
    set-option -p -q -t "$pane" @luni_signal "$signal" \; \
    refresh-client -S >/dev/null 2>&1 || true
}

git_meta=$(command git -C "$workdir" rev-parse --show-toplevel --absolute-git-dir 2>/dev/null) || git_meta=''
lines=("${(@f)git_meta}")
if (( ${#lines} < 2 )); then
  write_state 'STANDBY' '' '' 'standby'
  exit 0
fi

git_dir="${lines[2]}"
branch_head=''
branch_oid=''
operation=''
state=''
status_output=''
line=''
xy=''
x=''
y=''
staged=0
modified=0
untracked=0
deleted=0
renamed=0
conflicted=0
ahead=0
behind=0
state_parts=()
match=()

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

status_output=$(command git -C "$workdir" status --porcelain=v2 --branch --untracked-files=normal 2>/dev/null) || status_output=''
lines=("${(@f)status_output}")
for line in "${lines[@]}"; do
  if [[ $line == '# branch.oid '* ]]; then
    branch_oid="${line#\# branch.oid }"
    continue
  fi
  if [[ $line == '# branch.head '* ]]; then
    branch_head="${line#\# branch.head }"
    continue
  fi
  if [[ $line == '# branch.ab '* ]]; then
    if [[ $line =~ '^# branch\.ab \+([0-9]+) -([0-9]+)$' ]]; then
      ahead=${match[1]}
      behind=${match[2]}
    fi
    continue
  fi
  [[ ${#line} -ge 4 ]] || continue
  if [[ ${line[1]} == '?' ]]; then
    (( untracked++ ))
    continue
  fi
  [[ ${line[1]} == [12u] ]] || continue
  xy="${line[3,4]}"
  x="${xy[1]}"
  y="${xy[2]}"
  [[ ${line[1]} == 'u' ]] && (( conflicted++ ))
  [[ $x != '.' ]] && (( staged++ ))
  [[ $y != '.' ]] && (( modified++ ))
  [[ $x == 'D' || $y == 'D' ]] && (( deleted++ ))
  [[ $x == 'R' || $y == 'R' ]] && (( renamed++ ))
done

if [[ -n $branch_head && $branch_head != '(detached)' ]]; then
  branch="BRANCH $branch_head"
else
  [[ $branch_oid == '(initial)' || -z $branch_oid ]] && branch_oid='UNKNOWN'
  branch="DETACHED ${branch_oid[1,8]}"
fi

(( staged ))     && state_parts+=("+$staged")
(( modified ))   && state_parts+=("~$modified")
(( untracked ))  && state_parts+=("?$untracked")
(( deleted ))    && state_parts+=("-$deleted")
(( renamed ))    && state_parts+=("»$renamed")
(( conflicted )) && state_parts+=("!$conflicted")
(( ahead ))      && state_parts+=("↑$ahead")
(( behind ))     && state_parts+=("↓$behind")
(( ${#state_parts} )) && state="${(j: :)state_parts}"

if (( conflicted )); then
  signal='conflict'
elif [[ -n $operation ]]; then
  signal='operation'
elif [[ -n $state ]]; then
  signal='changed'
else
  signal='clean'
fi

write_state "$branch" "$operation" "$state" "$signal"
