#!/usr/bin/env zsh
set -u

root="${1:A}"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/luni-dashboard-regression.XXXXXX")
tmp="${tmp:A}"
socket="$tmp/astreo-luni"
repo="$tmp/repo"
count_file="$tmp/tmux-count"
wrapper_dir="$tmp/bin"
real_tmux=${commands[tmux]}

cleanup() {
  trap - EXIT HUP INT TERM
  builtin cd -q -- / 2>/dev/null || true
  "$real_tmux" -S "$socket" kill-server >/dev/null 2>&1 || true
  command rm -rf -- "$tmp"
}
trap cleanup EXIT HUP INT TERM

fail() {
  print -u2 -r -- "dashboard regression: $*"
  exit 1
}

assert_eq() {
  local expected="$1" actual="$2" label="$3"
  [[ $actual == "$expected" ]] || fail "$label: expected <$expected>, got <$actual>"
}

assert_contains() {
  local value="$1" token="$2" label="$3"
  [[ $value == *"$token"* ]] || fail "$label: <$value> does not contain <$token>"
}

pane_option() {
  "$real_tmux" -S "$socket" show-options -pqv -t "$pane" "$1"
}

tmux_invocations() {
  [[ -f $count_file ]] || { print 0; return; }
  wc -c <"$count_file" | tr -d ' '
}

command git init -q -b main "$repo"
command git -C "$repo" config user.name 'LUNI Regression'
command git -C "$repo" config user.email 'luni-regression@example.invalid'
print initial >"$repo/rename.txt"
print initial >"$repo/modify.txt"
print initial >"$repo/delete.txt"
print initial >"$repo/conflict.txt"
command git -C "$repo" add .
command git -C "$repo" commit -qm initial

"$real_tmux" -S "$socket" -f /dev/null new-session -d -s check -c "$repo" 'sleep 300'
pane=$("$real_tmux" -S "$socket" display-message -p -t check: '#{pane_id}')
export TMUX="$socket,0,0"
export TMUX_PANE="$pane"
export LUNI_FIXED_DASHBOARD=1
export LUNI_DASHBOARD_NO_AUTOSTART=1

builtin cd -q -- "$repo"
source "$root/shell/luni-dashboard.zsh"

assert_eq 'BRANCH main' "$(pane_option @luni_vcs_branch)" 'clean branch'
assert_eq '' "$(pane_option @luni_vcs_state)" 'clean state'
assert_eq 'clean' "$(pane_option @luni_signal)" 'clean signal'
assert_eq 17 "${#_LUNI_DASHBOARD_STATE}" 'bounded dashboard state'
assert_eq 0 "${#_LUNI_DASHBOARD_PENDING}" 'empty pending state after flush'
assert_eq 0 "${#_LUNI_DASHBOARD_QUEUE}" 'empty command queue after flush'

# Count external tmux clients after initial synchronization. An unchanged
# prompt must launch none; a changed prompt uses one batch plus one refresh.
mkdir -p "$wrapper_dir"
cat >"$wrapper_dir/tmux" <<'EOF_WRAPPER'
#!/bin/sh
printf x >>"$LUNI_TMUX_COUNT_FILE"
[ "${LUNI_TMUX_FORCE_FAIL:-0}" = 1 ] && exit 1
exec "$LUNI_REAL_TMUX" "$@"
EOF_WRAPPER
chmod +x "$wrapper_dir/tmux"
export LUNI_REAL_TMUX="$real_tmux"
export LUNI_TMUX_COUNT_FILE="$count_file"
path=("$wrapper_dir" $path)
rehash

: >"$count_file"
_luni_dashboard_update
assert_eq 0 "$(tmux_invocations)" 'unchanged prompt tmux clients'

: >"$count_file"
STARSHIP_CMD_STATUS=7 _luni_dashboard_update
assert_eq 2 "$(tmux_invocations)" 'changed prompt tmux clients'
assert_eq 7 "$(pane_option @luni_status)" 'changed exit status'
assert_eq 7 "$(pane_option @luni_exit)" 'changed exit evidence'
assert_eq 0 "${#_LUNI_DASHBOARD_QUEUE}" 'queue cleared after changed flush'

: >"$count_file"
STARSHIP_CMD_STATUS=7 _luni_dashboard_update
assert_eq 0 "$(tmux_invocations)" 'unchanged error prompt tmux clients'
unset STARSHIP_CMD_STATUS

# Values remain one tmux argument even when they contain command separators,
# line breaks, format syntax, or wide Unicode. Cleaning must be deterministic.
_luni_dashboard_set @luni_loc_full $'alpha;beta\n#[fg=red]雪'
_luni_dashboard_flush
assert_eq 'alpha;beta ·(fg=red)雪' "$(pane_option @luni_loc_full)" 'safe batched value'
_luni_dashboard_update

# A transient tmux failure invalidates the local cache. The next prompt must
# resend the complete state instead of assuming the pane already has it.
export LUNI_TMUX_FORCE_FAIL=1
STARSHIP_CMD_STATUS=9 _luni_dashboard_update
assert_eq 0 "${#_LUNI_DASHBOARD_STATE}" 'state invalidated after failed batch'
unset LUNI_TMUX_FORCE_FAIL
: >"$count_file"
STARSHIP_CMD_STATUS=9 _luni_dashboard_update
assert_eq 2 "$(tmux_invocations)" 'failed batch retried on next prompt'
assert_eq 17 "${#_LUNI_DASHBOARD_STATE}" 'state restored after retry'
unset STARSHIP_CMD_STATUS

# Porcelain v2 parsing: staged rename, unstaged modification/deletion and an
# untracked file must preserve the existing evidence vocabulary and ordering.
command git mv "$repo/rename.txt" "$repo/renamed.txt"
print changed >>"$repo/modify.txt"
rm "$repo/delete.txt"
print untracked >"$repo/untracked.txt"
_luni_dashboard_update
assert_eq '+1 ~2 ?1 -1 »1' "$(pane_option @luni_vcs_state)" 'mixed Git state'
assert_eq 'changed' "$(pane_option @luni_signal)" 'mixed Git signal'

# A repository change made outside the pane does not run precmd. The focus
# helper must independently refresh the four Git-backed options.
command git reset -q --hard HEAD
command git clean -qfd
print external >"$repo/external.txt"
command zsh "$root/shell/luni-dashboard-refresh.zsh" "$pane" "$repo"
assert_eq '?1' "$(pane_option @luni_vcs_state)" 'focus refresh external Git state'
assert_eq 'changed' "$(pane_option @luni_signal)" 'focus refresh external signal'
command rm "$repo/external.txt"
command zsh "$root/shell/luni-dashboard-refresh.zsh" "$pane" "$repo"
assert_eq '' "$(pane_option @luni_vcs_state)" 'focus refresh clean Git state'
assert_eq 'clean' "$(pane_option @luni_signal)" 'focus refresh clean signal'

command git reset -q --hard HEAD
command git clean -qfd
command git switch -q --detach HEAD
_luni_dashboard_update
short_head=$(command git rev-parse --short=8 HEAD)
assert_eq "DETACHED $short_head" "$(pane_option @luni_vcs_branch)" 'detached branch'
command git switch -q main

# A local upstream is enough to exercise simultaneous ahead/behind counts.
command git branch upstream-base
print main >"$repo/conflict.txt"
command git add conflict.txt
command git commit -qm main-change
command git switch -q upstream-base
print upstream >"$repo/conflict.txt"
command git add conflict.txt
command git commit -qm upstream-change
command git switch -q main
command git branch --set-upstream-to=upstream-base main >/dev/null
_luni_dashboard_update
assert_contains "$(pane_option @luni_vcs_state)" '↑1' 'ahead evidence'
assert_contains "$(pane_option @luni_vcs_state)" '↓1' 'behind evidence'

command git merge upstream-base >/dev/null 2>&1 || true
_luni_dashboard_update
assert_eq 'MERGING' "$(pane_option @luni_vcs_operation)" 'merge operation'
assert_eq 'conflict' "$(pane_option @luni_signal)" 'merge conflict signal'
assert_contains "$(pane_option @luni_vcs_state)" '!1' 'merge conflict evidence'
command git merge --abort

# Operation sentinels are read from the absolute Git dir and preserve their
# existing priority without additional Git subprocesses.
git_dir=$(command git -C "$repo" rev-parse --absolute-git-dir)
mkdir "$git_dir/rebase-merge"
_luni_dashboard_update
assert_eq 'REBASING' "$(pane_option @luni_vcs_operation)" 'rebase operation'
rmdir "$git_dir/rebase-merge"
for operation_file label expected in \
  CHERRY_PICK_HEAD cherry-pick CHERRY-PICK \
  REVERT_HEAD revert REVERTING \
  BISECT_LOG bisect BISECTING
do
  : >"$git_dir/$operation_file"
  _luni_dashboard_update
  assert_eq "$expected" "$(pane_option @luni_vcs_operation)" "$label operation"
  rm "$git_dir/$operation_file"
done

# Unborn branches and linked worktrees exercise porcelain-v2 header variants
# and nonstandard absolute Git directories.
unborn="$tmp/unborn"
command git init -q -b embryonic "$unborn"
builtin cd -q -- "$unborn"
_luni_dashboard_update
assert_eq 'BRANCH embryonic' "$(pane_option @luni_vcs_branch)" 'unborn branch'
assert_eq '' "$(pane_option @luni_vcs_state)" 'unborn state'

worktree="$tmp/worktree"
command git -C "$repo" worktree add -q -b telemetry-worktree "$worktree" main
builtin cd -q -- "$worktree"
assert_eq 'telemetry-worktree' "$(command git -C "$PWD" branch --show-current)" 'linked worktree fixture'
_luni_dashboard_update
assert_eq 'BRANCH telemetry-worktree' "$(pane_option @luni_vcs_branch)" 'linked worktree branch'
builtin cd -q -- "$repo"

# Runtime context remains data-first and cached while still updating the pane.
_LUNI_RUNTIME_CACHE_KEY=''
CONDA_DEFAULT_ENV='orbit-long' _luni_dashboard_update
assert_contains "$(pane_option @luni_context_full)" 'CONDA orbit-long · PY ' 'Conda context'
assert_contains "$(pane_option @luni_context_short)" 'CONDA orbit-l… · PY ' 'compact Conda context'

# Reproduce a logical symlink PWD whose Git root is physical. LOC must keep the
# logical full path while deriving medium/short forms without repeated roots.
mkdir -p "$repo/subdir"
ln -s "$repo" "$tmp/logical-repo"
builtin cd -q -L -- "$tmp/logical-repo/subdir"
assert_eq "$tmp/logical-repo/subdir" "$PWD" 'logical LOC fixture'
assert_eq "$repo" "${_LUNI_DASHBOARD_STATE[@luni_loc_full]}" 'pre-update LOC cache'
_luni_dashboard_update
assert_eq "$tmp/logical-repo/subdir" "${_LUNI_DASHBOARD_STATE[@luni_loc_full]}" 'post-update LOC cache'
assert_eq "$tmp/logical-repo/subdir" "$(pane_option @luni_loc_full)" 'logical full LOC'
assert_eq "/…/repo/subdir" "$(pane_option @luni_loc_medium)" 'physical medium LOC'
assert_eq "/…/repo/subdir" "$(pane_option @luni_loc_short)" 'physical short LOC'

# Re-sourcing is idempotent: one precmd hook, bounded state, and no retained
# queue/pending arguments after repeated unchanged updates.
source "$root/shell/luni-dashboard.zsh"
hook_count=0
for hook in "${precmd_functions[@]}"; do
  [[ $hook == _luni_dashboard_update ]] && (( ++hook_count ))
done
assert_eq 1 "$hook_count" 'single dashboard precmd hook'
repeat 100 _luni_dashboard_update
assert_eq 17 "${#_LUNI_DASHBOARD_STATE}" 'bounded state after repeated updates'
assert_eq 0 "${#_LUNI_DASHBOARD_PENDING}" 'bounded pending state after repeated updates'
assert_eq 0 "${#_LUNI_DASHBOARD_QUEUE}" 'bounded queue after repeated updates'

print 'dashboard regression: ok'
