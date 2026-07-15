#!/usr/bin/env sh
set -u

root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
static_only=0
case "${1:-}" in
  '') ;;
  --static) static_only=1 ;;
  -h|--help)
    printf 'Usage: ./self-check.sh [--static]\n'
    printf '  --static  Skip checks that require installed Ghostty, Starship, or Zsh binaries.\n'
    exit 0
    ;;
  *) printf 'Unknown option: %s\n' "$1" >&2; exit 2 ;;
esac

pass_count=0
warn_count=0
fail_count=0
pass() { pass_count=$((pass_count + 1)); printf 'PASS  %s\n' "$1"; }
warn() { warn_count=$((warn_count + 1)); printf 'WARN  %s\n' "$1"; }
fail() { fail_count=$((fail_count + 1)); printf 'FAIL  %s\n' "$1"; }

printf 'Astreo / LUNI Ghostty 2.7.1 self-check\n'
printf 'Package: %s\n\n' "$root"

# POSIX shell syntax for every installer/diagnostic script.
shell_failed=0
for script in "$root"/*.sh "$root"/shell/*.sh "$root"/tests/*.sh; do
  [ -f "$script" ] || continue
  if sh -n "$script" 2>/dev/null; then :; else
    fail "POSIX shell syntax: $(basename "$script")"
    shell_failed=1
  fi
done
[ "$shell_failed" -eq 0 ] && pass 'POSIX shell syntax for package scripts'

if command -v python3 >/dev/null 2>&1; then
  if python3 - "$root" <<'PY'
from __future__ import annotations
import json
import re
import sys
from pathlib import Path

root = Path(sys.argv[1]).resolve()
layer = root / "astreo-luni"
errors: list[str] = []
notes: list[str] = []

toml_reader = None
toml_reader_name = ""
try:
    import tomllib as toml_reader
    toml_reader_name = "tomllib"
except ImportError:
    try:
        import tomli as toml_reader
        toml_reader_name = "tomli"
    except ImportError:
        try:
            # Apple's Python 3.9 normally ships pip with a vendored copy of tomli.
            # Using it avoids asking the user to install another package.
            from pip._vendor import tomli as toml_reader
            toml_reader_name = "pip-vendored tomli"
        except ImportError:
            toml_reader = None
            toml_reader_name = "built-in prompt-format compatibility reader"

notes.append(f"TOML validation backend: {toml_reader_name}")

def read_prompt_config(path: Path) -> dict:
    """Load full TOML when possible; otherwise read the root prompt format safely.

    The structural checks below only consume the root-level `format` string.  A
    small dependency-free reader keeps those checks available on Python <3.11
    installations that have neither tomli nor pip.  When Starship is installed,
    its native render check still validates the complete TOML document.
    """
    if toml_reader is not None:
        # `loads(str)` works across tomllib and both old/new tomli releases;
        # their `load()` functions disagree on whether the file must be binary.
        return toml_reader.loads(path.read_text(encoding="utf-8"))

    text = path.read_text(encoding="utf-8")
    match = re.search(r'(?m)^format[ \t]*=[ \t]*("""|\'\'\')', text)
    single = None if match is not None else re.search(
        r'(?m)^format[ \t]*=[ \t]*("(?:[^"\\]|\\.)*")[ \t]*$', text
    )
    if match is None and single is None:
        raise ValueError("root-level format string not found")
    start_pos = match.start() if match is not None else single.start()
    if re.search(r'(?m)^\s*\[\[?[^\n]+', text[:start_pos]):
        raise ValueError("format must be declared before the first TOML table")
    if single is not None:
        return {"format": json.loads(single.group(1))}
    delimiter = match.group(1)
    start = match.end()
    end = text.find(delimiter, start)
    if end < 0:
        raise ValueError("unterminated multiline format string")
    value = text[start:end]
    if value.startswith("\r\n"):
        value = value[2:]
    elif value.startswith("\n"):
        value = value[1:]
    return {"format": value}

# Starship TOML structure and the requested visual separation.
prompt_data: dict[str, dict] = {}
for rel in ("prompt/starship.toml", "prompt/starship.compact.toml", "prompt/starship.fixed.toml"):
    path = root / rel
    try:
        data = read_prompt_config(path)
        prompt_data[rel] = data
    except Exception as exc:
        errors.append(f"{rel}: TOML/prompt-format parse failed: {exc}")
        continue
    fmt = data.get("format", "")
    if rel != "prompt/starship.fixed.toml":
        if "$directory" not in fmt or "INPUT" not in fmt:
            errors.append(f"{rel}: missing independent workdir or INPUT region")
        if "$fill" not in fmt:
            errors.append(f"{rel}: missing fill divider")
        if "\n\n" not in fmt or "INPUT" not in fmt:
            errors.append(f"{rel}: prompt state is not separated from input by an air gap")
    else:
        if "INPUT" not in fmt or "$character" not in fmt:
            errors.append(f"{rel}: fixed profile is missing the manual input channel")
        for repeated in ("$directory", "$git_branch", "$conda", "$fill", "WORKCELL", "RUNTIME", "VCS"):
            if repeated in fmt:
                errors.append(f"{rel}: telemetry token {repeated} would repeat in scrollback")
default_fmt = prompt_data.get("prompt/starship.toml", {}).get("format", "")
for token in ("ASTREO // DEEP-SPACE SYSTEMS", "$git_metrics", "${custom.no_repo}"):
    if token not in default_fmt:
        errors.append(f"prompt/starship.toml: missing personalized/detail token {token}")

# Resolve every config-file edge relative to the file that contains it.
def parse_config(path: Path, seen: set[Path]) -> None:
    path = path.resolve()
    try:
        path.relative_to(root)
    except ValueError:
        errors.append(f"config include escapes package root: {path}")
        return
    if path in seen:
        return
    seen.add(path)
    if not path.is_file():
        errors.append(f"missing config file: {path.relative_to(root)}")
        return
    for n, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = (x.strip() for x in line.split("=", 1))
        if key == "config-file":
            raw_child = value.strip('"')
            optional = raw_child.startswith("?")
            if optional:
                raw_child = raw_child[1:]
            child = Path(raw_child)
            if child.is_absolute():
                errors.append(f"{path.relative_to(root)}:{n}: absolute config-file path {child}")
                continue
            resolved = (path.parent / child).resolve()
            if optional and not resolved.exists():
                continue
            parse_config(resolved, seen)

for entry in (
    "config.ghostty", "config.macos.ghostty", "config.linux.ghostty",
    "validate-all.ghostty",
    "astreo-luni/entry.universal.ghostty",
    "astreo-luni/entry.macos.ghostty",
    "astreo-luni/entry.linux.ghostty",
):
    parse_config(root / entry, set())

# Theme integrity, contrast, and luminance roles.
hex_re = re.compile(r"^#[0-9A-Fa-f]{6}$")
required = {
    "background", "foreground", "cursor-color", "cursor-text",
    "selection-background", "selection-foreground", "split-divider-color",
    "unfocused-split-fill", "search-background", "search-foreground",
    "search-selected-background", "search-selected-foreground",
}

def luminance(h: str) -> float:
    vals = [int(h[i:i+2], 16) / 255 for i in (1, 3, 5)]
    vals = [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in vals]
    return 0.2126 * vals[0] + 0.7152 * vals[1] + 0.0722 * vals[2]

def contrast(a: str, b: str) -> float:
    x, y = luminance(a), luminance(b)
    return (max(x, y) + 0.05) / (min(x, y) + 0.05)

theme_values: dict[str, dict[str, str]] = {}
for theme in ("Astreo LUNI Light", "Astreo LUNI Dark"):
    path = root / "themes" / theme
    values: dict[str, str] = {}
    palette: dict[int, str] = {}
    for n, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if "=" not in line:
            errors.append(f"{theme}:{n}: malformed line")
            continue
        key, value = (x.strip() for x in line.split("=", 1))
        if key == "palette":
            try:
                idx_s, color = value.split("=", 1)
                idx = int(idx_s)
            except Exception:
                errors.append(f"{theme}:{n}: malformed palette entry")
                continue
            if idx in palette:
                errors.append(f"{theme}:{n}: duplicate palette index {idx}")
            palette[idx] = color
        else:
            values[key] = value
    theme_values[theme] = values
    missing = sorted(required - values.keys())
    if missing:
        errors.append(f"{theme}: missing keys {', '.join(missing)}")
    if set(palette) != set(range(16)):
        errors.append(f"{theme}: palette indices must be exactly 0..15")
    for key, color in [*values.items(), *[(f"palette[{i}]", c) for i, c in palette.items()]]:
        if not hex_re.fullmatch(color):
            errors.append(f"{theme}: invalid color {key}={color}")
    if "background" in values and "foreground" in values:
        ratio = contrast(values["background"], values["foreground"])
        if ratio < 7:
            errors.append(f"{theme}: foreground/background contrast too low ({ratio:.2f})")
        notes.append(f"{theme} foreground contrast {ratio:.2f}:1")
    for surface, ink, label in (
        ("cursor-color", "cursor-text", "cursor"),
        ("selection-background", "selection-foreground", "selection"),
        ("search-background", "search-foreground", "search"),
        ("search-selected-background", "search-selected-foreground", "selected search"),
    ):
        if surface in values and ink in values:
            ratio = contrast(values[surface], values[ink])
            if ratio < 4.5:
                errors.append(f"{theme}: {label} contrast too low ({ratio:.2f})")

light_bg = theme_values.get("Astreo LUNI Light", {}).get("background")
dark_bg = theme_values.get("Astreo LUNI Dark", {}).get("background")
if light_bg and luminance(light_bg) < 0.72:
    errors.append("light theme background is not a ceramic/off-white surface")
if light_bg and luminance(light_bg) > 0.80:
    errors.append("light theme background is too luminous for a low-glare work surface")
if dark_bg and luminance(dark_bg) > 0.02:
    errors.append("dark theme background is not near-black graphite")

common = (layer / "profiles/common.ghostty").read_text(encoding="utf-8")
macos = (layer / "profiles/macos.ghostty").read_text(encoding="utf-8")
workflow = (layer / "profiles/workflow.ghostty").read_text(encoding="utf-8")
key_common = (layer / "profiles/keybinds.ghostty").read_text(encoding="utf-8")
key_linux = (layer / "profiles/keybinds-linux.ghostty").read_text(encoding="utf-8")
key_macos = (layer / "profiles/keybinds-macos.ghostty").read_text(encoding="utf-8")
if "font-thicken" in common:
    errors.append("macOS-only font-thicken leaked into common profile")
if not re.search(r"^window-theme\s*=\s*system\s*$", macos, re.M):
    errors.append("macOS profile must use window-theme = system")
if "shell-integration-features = cursor,title,path,ssh-env,ssh-terminfo" not in workflow:
    errors.append("workflow profile missing intended shell integration feature set")
if re.search(r"^keybind\s*=\s*global:", key_common, re.M) or re.search(r"^keybind\s*=\s*global:", key_linux, re.M):
    errors.append("macOS-only global keybind leaked into common/Linux profile")
if "global:cmd+backquote=toggle_quick_terminal" not in key_macos:
    errors.append("macOS global facility-console shortcut missing")
if "theme = dark:Astreo LUNI Dark,light:Astreo LUNI Light" not in common:
    errors.append("common profile missing dual-mode theme mapping")

# Command palette entries use Ghostty's canonical field-value quoting. The
# write_scrollback_file action is valid as a keybind but Ghostty 1.3.1 rejects
# it inside a custom palette entry, so it must stay in the platform keymaps.
palette_lines = [
    line.strip() for line in workflow.splitlines()
    if line.strip().startswith("command-palette-entry")
]
palette_pattern = re.compile(
    r'^command-palette-entry\s*=\s*title:"[^"]+",description:"[^"]+",action:"[^"]+"$'
)
if len(palette_lines) != 8:
    errors.append(f"expected 8 custom command-palette entries, found {len(palette_lines)}")
for line in palette_lines:
    if not palette_pattern.fullmatch(line):
        errors.append(f"non-canonical command-palette entry: {line}")
    if "write_scrollback_file" in line:
        errors.append("write_scrollback_file must not be used in a Ghostty 1.3.1 custom palette entry")
if "cmd+shift+e=write_scrollback_file:open" not in key_macos:
    errors.append("macOS session-log export keybind missing")
if "ctrl+shift+e=write_scrollback_file:open" not in key_linux:
    errors.append("Linux session-log export keybind missing")

# Optional asset references are resolved relative to each optional config.
for path in (layer / "optional").glob("*.ghostty"):
    for n, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        line = raw.strip()
        if re.match(r"^background-image\s*=", line):
            value = line.split("=", 1)[1].strip().strip('"')
            asset = (path.parent / value).resolve()
            try:
                asset.relative_to(layer)
            except ValueError:
                errors.append(f"{path.name}:{n}: background asset escapes package layer")
                continue
            if not asset.is_file():
                errors.append(f"{path.name}:{n}: missing background asset {value}")

# zsh-syntax-highlighting style names against the official main-highlighter set.
allowed = {
    "unknown-token", "reserved-word", "alias", "suffix-alias", "global-alias",
    "builtin", "function", "command", "precommand", "commandseparator",
    "hashed-command", "autodirectory", "path", "path_pathseparator",
    "path_prefix", "path_prefix_pathseparator", "globbing", "history-expansion",
    "command-substitution", "command-substitution-unquoted", "command-substitution-quoted",
    "command-substitution-delimiter", "command-substitution-delimiter-unquoted",
    "command-substitution-delimiter-quoted", "process-substitution",
    "process-substitution-delimiter", "arithmetic-expansion", "single-hyphen-option",
    "double-hyphen-option", "back-quoted-argument", "back-quoted-argument-unclosed",
    "back-quoted-argument-delimiter", "single-quoted-argument",
    "single-quoted-argument-unclosed", "double-quoted-argument",
    "double-quoted-argument-unclosed", "dollar-quoted-argument",
    "dollar-quoted-argument-unclosed", "rc-quote", "dollar-double-quoted-argument",
    "back-double-quoted-argument", "back-dollar-quoted-argument", "assign",
    "redirection", "comment", "named-fd", "numeric-fd", "arg0", "default",
}
zsh_text = (root / "shell/luni-zsh.zsh").read_text(encoding="utf-8")
used = set(re.findall(r"ZSH_HIGHLIGHT_STYLES\[([^]]+)\]", zsh_text))
unknown = sorted(used - allowed)
if unknown:
    errors.append("unknown zsh highlight style keys: " + ", ".join(unknown))
if "functions[_zsh_highlight]" not in zsh_text:
    errors.append("zsh profile does not guard against duplicate plugin sourcing")

# Fixed-dashboard structure and isolation invariants.
dashboard_zsh = (root / "shell/luni-dashboard.zsh").read_text(encoding="utf-8")
dashboard_refresh = (root / "shell/luni-dashboard-refresh.zsh").read_text(encoding="utf-8")
dashboard_tmux = (root / "tmux/luni-dashboard.conf").read_text(encoding="utf-8")
cleanup_text = (root / "shell/luni-session-cleanup.sh").read_text(encoding="utf-8")
top_right_line = next((line for line in dashboard_tmux.splitlines() if line.startswith("set -g @luni_top_right ")), "")
evidence_right_line = next((line for line in dashboard_tmux.splitlines() if line.startswith("set -g @luni_evidence_right ")), "")
for token in ("-L astreo-luni", "TERM_PROGRAM:-} == ghostty", "TMUX_PANE", "@luni_workcell", "start-server", "source-file", "_luni_session", "luni-session-cleanup.sh"):
    if token not in dashboard_zsh:
        errors.append(f"fixed-dashboard bridge missing isolation/state token {token}")
for token in (
    "set -g status 4", "set -g status-position top", "status-format[0]",
    "status-format[1]", "status-format[2]", "status-format[3]",
    "destroy-unattached on", "set-hook -gu client-detached", "pane-focus-in",
    "LUNI_DASHBOARD_REFRESH", "@luni_config_version",
    "@luni_epoch", "2440587.5", "#{T:@luni_epoch}",
    "@luni_context_full", "@luni_vcs_branch", "@luni_exit", "@luni_status", "@luni_signal",
    "● READY", "REVIEW EXIT #{@luni_exit}", "window_width", "window_panes",
    "MEMORY TRACE", "OBSERVATION CELL", "OPERATOR CHANNEL", "EVIDENCE", "TIME ",
    "copy_position", "copy_position_limit", "pane_in_mode", 'copy-mode-position-format ""',
    "#{R:─", "#{R: ", "#{e|>=:", "#{e|-:", "#{w:",
    "╭─", "─╮", "│", "╰─", "─╯",
):
    if token not in dashboard_tmux:
        errors.append(f"tmux dashboard missing fixed-status token {token}")
for token in ("status --porcelain=v2 --branch", "@luni_vcs_branch", "refresh-client -S"):
    if token not in dashboard_refresh:
        errors.append(f"focus refresh helper missing token {token}")
if "colour10" not in dashboard_tmux or "colour14" not in dashboard_tmux:
    errors.append("tmux dashboard is not using theme-adaptive ANSI semantic colours")
for token in (
    "set -su terminal-features",
    'terminal-features[3] "xterm-ghostty:RGB:clipboard:focus:hyperlinks:title:extkeys"',
):
    if token not in dashboard_tmux:
        errors.append(f"tmux dashboard missing idempotent terminal feature token {token}")
if "set -as terminal-features" in dashboard_tmux:
    errors.append("tmux dashboard still appends terminal features on every source")
if "copy_position" in top_right_line:
    errors.append("ARCHIVE top rail still duplicates the history position")
if "%H:%M" not in top_right_line or "2440587.5" not in top_right_line:
    errors.append("ARCHIVE top rail is missing its current observation clock")
for token in ("top_line_time", "#{E:@luni_history_clock}", "#{E:@luni_history_date}", "#[fg=default]· #[bold]JD", "#[fg=default]· #[bold]TIME"):
    if token not in top_right_line:
        errors.append(f"ARCHIVE top rail missing historical-time token {token}")
for token in ("set -g @luni_history_clock", "set -g @luni_history_date", "#{t:top_line_time}"):
    if token not in dashboard_tmux:
        errors.append(f"tmux dashboard missing safe historical clock token {token}")
if "t/f/" in top_right_line:
    errors.append("ARCHIVE clock still uses strftime percent tokens that can become current time")
for token in ("MEMORY TRACE", "copy_position", "copy_position_limit"):
    if token not in evidence_right_line:
        errors.append(f"MEMORY TRACE rail missing history token {token}")
if "pane_current_command" in dashboard_tmux or "CODEX" in dashboard_tmux or "CLAUDE" in dashboard_tmux:
    errors.append("tmux dashboard retains tool-specific process personalization")
if "width=" in dashboard_tmux or "align=" in dashboard_tmux:
    errors.append("tmux dashboard still relies on styled width/alignment clipping")
if "kill-session" in dashboard_tmux:
    errors.append("tmux dashboard retains manual detach-time session killing")
if "new-session -A" in dashboard_zsh:
    errors.append("fixed-dashboard launcher may reattach a stale copy-mode session")
for token in ("#{=/60/…:@luni_loc_full}", "#{=/38/…:@luni_loc_medium}", "#{=/32/…:@luni_loc_short}"):
    if token not in dashboard_tmux:
        errors.append(f"tmux dashboard missing responsive LOC form {token}")
for token in ("ASTREO // DEEP-SPACE SYSTEMS", "[ LUNI ]", "LOC ", "LOCAL INSTRUMENT", "INSTRUMENT ", "INST ", "EVIDENCE ", "EVID "):
    if token not in dashboard_tmux:
        errors.append(f"tmux dashboard missing responsive-layout token {token}")
if "_LUNI_RUNTIME_CACHE_KEY" not in dashboard_zsh or "_LUNI_RUNTIME_CACHE_TOOLS" not in dashboard_zsh:
    errors.append("fixed-dashboard runtime version detection is not cached")
for token in (
    "_LUNI_DASHBOARD_STATE", "_LUNI_DASHBOARD_PENDING", "_LUNI_DASHBOARD_QUEUE",
    "_luni_dashboard_flush", 'command tmux "${_LUNI_DASHBOARD_QUEUE[@]}"',
    "status --porcelain=v2 --branch", "rev-parse --show-toplevel --absolute-git-dir",
):
    if token not in dashboard_zsh:
        errors.append(f"fixed-dashboard optimization missing token {token}")
if "command tmux set-option" in dashboard_zsh:
    errors.append("fixed-dashboard still launches one tmux client per pane option")
if dashboard_zsh.count("command git -C") != 2:
    errors.append("fixed-dashboard Git telemetry is not consolidated to two commands")
if 'physical_pwd="${PWD:A}"' not in dashboard_zsh:
    errors.append("fixed-dashboard LOC does not normalize logical and physical paths")
for token in ("_LUNI_PROJECT_IS_GIT", "@luni_loc_full", "@luni_loc_medium", "@luni_loc_short", "@luni_signal", "@luni_context_full", "@luni_context_short"):
    if token not in dashboard_zsh:
        errors.append(f"fixed-dashboard bridge missing location/signal token {token}")
for token in ("workcell-*", "session_attached", "if-shell -F", "kill-session -t"):
    if token not in cleanup_text:
        errors.append(f"session cleanup helper missing safety token {token}")
field_guide = (root / "STATUS-FIELDS.md").read_text(encoding="utf-8")
for token in ("LOC", "STANDBY", "CELL n", "MEMORY TRACE", "EXIT n", "CONT", "OPERATOR CHANNEL", "OBSERVATION CELL", "CONDA name", "TIME"):
    if token not in field_guide:
        errors.append(f"status field guide missing documented state {token}")

# Installer safety invariants.
install_text = (root / "install.sh").read_text(encoding="utf-8")
shell_install_text = (root / "install-shell.sh").read_text(encoding="utf-8")
if 'config-file = astreo-luni/$entry' not in install_text:
    errors.append("Ghostty installer is not using the namespaced managed include")
if 'rm -rf "$dst_dir/profiles"' in install_text:
    errors.append("Ghostty installer still deletes generic user profile directories")
marker_pos = shell_install_text.find("unbalanced or duplicated Astreo / LUNI markers")
copy_pos = shell_install_text.find('install_file_if_changed "$prompt_src"')
if marker_pos < 0 or copy_pos < 0 or marker_pos > copy_pos:
    errors.append("shell marker validation does not occur before configuration copies")
for token in (
    "--fixed-dashboard", "prompt/starship.fixed.toml", "missing=\"$missing tmux\"",
    "starship.classic.toml", "_LUNI_USE_FIXED_PROMPT", "_LUNI_SHELL_ACTIVE",
    "TERM_PROGRAM:-} == ghostty", "every other terminal keeps its original prompt", "*/astreo-luni",
    "installed_ghostty_workflow", "LUNI // Export Session Log", "send-keys -X cancel",
    "Astreo / LUNI cwd guard", "/bin/pwd -P", "profile_body", "luni-session-cleanup.sh",
    "tmux -L astreo-luni source-file", "pruned detached legacy workcells",
    "luni-dashboard-refresh.zsh", "LUNI_DASHBOARD_REFRESH",
):
    if token not in shell_install_text:
        errors.append(f"shell installer missing fixed-dashboard integration token {token}")
for token in ("install_file_if_changed", "replace_file_if_changed", "cmp -s"):
    if token not in shell_install_text:
        errors.append(f"shell installer missing idempotent-write token {token}")
for token in ("config_changed", "package_changed", "diff -qr", "cmp -s"):
    if token not in install_text:
        errors.append(f"Ghostty installer missing idempotent-write token {token}")

for note in notes:
    print("NOTE  " + note)
if errors:
    for error in errors:
        print("ERROR " + error)
    raise SystemExit(1)
PY
  then
    pass 'Prompt structure, include graph, themes, assets, separation, and Zsh style keys'
  else
    fail 'Python structural validation'
  fi
else
  warn 'python3 unavailable; TOML/theme/include validation skipped'
fi

if [ "$static_only" -eq 0 ]; then
  if "$root/tests/install-idempotence.sh" "$root" >/dev/null 2>&1; then
    pass 'Shell and Ghostty installers avoid no-op backup growth'
  else
    fail 'Installer idempotence and backup growth regression'
    "$root/tests/install-idempotence.sh" "$root" >&2 || true
  fi

  if command -v zsh >/dev/null 2>&1; then
    if zsh -n "$root/shell/luni-zsh.zsh" >/dev/null 2>&1 \
      && zsh -n "$root/shell/luni-dashboard.zsh" >/dev/null 2>&1 \
      && zsh -n "$root/shell/luni-dashboard-refresh.zsh" >/dev/null 2>&1; then
      pass 'Zsh native syntax parse for syntax and fixed-dashboard layers'
    else
      fail 'Zsh native syntax parse'
    fi

    if zsh -dfi -c 'source "$1" "$2"' zsh \
      "$root/tests/luni-dashboard-regression.zsh" "$root" >/dev/null 2>&1
    then
      pass 'Dashboard state, Git, runtime, LOC, batching, and hook regression'
    else
      fail 'Dashboard behavioral regression'
      zsh -dfi -c 'source "$1" "$2"' zsh \
        "$root/tests/luni-dashboard-regression.zsh" "$root" >&2 || true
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
    if [ -n "$syntax_file" ]; then
      if LUNI_PROFILE="$root/shell/luni-zsh.zsh" zsh -dfi -c         'source "$LUNI_PROFILE"; (( ${+functions[_zsh_highlight]} ))' >/dev/null 2>&1
      then
        pass 'Zsh syntax-highlighting profile loads interactively'
      else
        fail 'Zsh syntax-highlighting profile interactive load'
      fi
    else
      warn 'zsh-syntax-highlighting not installed; interactive plugin load skipped'
    fi
  else
    warn 'zsh not installed in this environment; native Zsh parse skipped'
  fi

  if command -v starship >/dev/null 2>&1; then
    starship_failed=0
    for cfg in "$root/prompt/starship.toml" "$root/prompt/starship.compact.toml" "$root/prompt/starship.fixed.toml"; do
      if STARSHIP_CONFIG="$cfg" STARSHIP_SHELL=zsh starship prompt >/dev/null 2>&1; then :; else
        fail "Starship native render: $(basename "$cfg")"
        starship_failed=1
      fi
    done
    [ "$starship_failed" -eq 0 ] && pass 'Starship native render for all three prompt profiles'
  else
    warn 'starship not installed in this environment; native prompt render skipped'
  fi

  if command -v tmux >/dev/null 2>&1; then
    tmux_socket="luni-self-check-$$"
    tmux_log=$(mktemp "${TMPDIR:-/tmp}/luni-tmux-validate.XXXXXX")
    tmux_render=$(mktemp "${TMPDIR:-/tmp}/luni-tmux-render.XXXXXX")
    tmux_status=0
    {
      tmux -L "$tmux_socket" -f /dev/null new-session -d -s check
      # Keep the validation session alive while the global native cleanup
      # policy is loaded; new sessions still inherit destroy-unattached=on.
      tmux -L "$tmux_socket" set-option -t check destroy-unattached off
      tmux -L "$tmux_socket" source-file "$root/tmux/luni-dashboard.conf"
      # Repeated launcher/source-file cycles must not grow server arrays.
      feature_reload=0
      while [ "$feature_reload" -lt 10 ]; do
        tmux -L "$tmux_socket" source-file "$root/tmux/luni-dashboard.conf"
        feature_reload=$((feature_reload + 1))
      done
      [ "$(tmux -L "$tmux_socket" show-options -sv terminal-features | wc -l | tr -d ' ')" = "4" ]
      [ "$(tmux -L "$tmux_socket" show-options -sv 'terminal-features[3]')" = "xterm-ghostty:RGB:clipboard:focus:hyperlinks:title:extkeys" ]
      [ "$(tmux -L "$tmux_socket" show-options -gv status)" = "4" ]
      [ "$(tmux -L "$tmux_socket" show-options -gv status-position)" = "top" ]
      [ "$(tmux -L "$tmux_socket" show-options -gv destroy-unattached)" = "on" ]
      ! tmux -L "$tmux_socket" show-hooks -g client-detached 2>/dev/null | grep -Fq 'kill-session'
      tmux -L "$tmux_socket" show-hooks -g pane-focus-in 2>/dev/null | grep -Fq 'LUNI_DASHBOARD_REFRESH'

      tmux -L "$tmux_socket" set-option -p -t check: @luni_context_full 'CONDA extraordinarily-long-research-environment · PY 3.14.6 · NODE 24.0.0 · RS 1.90.0'
      tmux -L "$tmux_socket" set-option -p -t check: @luni_context_short 'CONDA extraor… · PY 3.14.6'
      tmux -L "$tmux_socket" set-option -p -t check: @luni_vcs_branch 'BRANCH feature/very-long-observation-pipeline-redesign'
      tmux -L "$tmux_socket" set-option -p -t check: @luni_vcs_operation 'REBASING'
      tmux -L "$tmux_socket" set-option -p -t check: @luni_vcs_state '+28 ~17 ?9 -3 »4 ↑12 ↓7'
      tmux -L "$tmux_socket" set-option -p -t check: @luni_signal 'operation'
      tmux -L "$tmux_socket" set-option -p -t check: @luni_loc_full '~/Projects/deep-space-observation/analysis/pipelines/spectrometry/current-run/notebooks'
      tmux -L "$tmux_socket" set-option -p -t check: @luni_loc_medium '~/…/deep-space-observation/analysis/current-run/notebooks'
      tmux -L "$tmux_socket" set-option -p -t check: @luni_loc_short '~/…/deep-space-observation/…/notebooks'
      tmux -L "$tmux_socket" set-option -p -t check: @luni_duration 'ΔT 48.3s'
      tmux -L "$tmux_socket" set-option -p -t check: @luni_exit '127'
      tmux -L "$tmux_socket" set-option -p -t check: @luni_status '127'

      # Unix epoch 0 is the Julian Date reference 2440587.5. This also proves
      # that the dashboard performs the conversion without an external command.
      tmux -L "$tmux_socket" set-option -g @luni_epoch '0'
      [ "$(tmux -L "$tmux_socket" display-message -p '#{e|+|f|6:2440587.5,#{e|/|f|10:#{T:@luni_epoch},86400}}')" = "2440587.500000" ]
      tmux -L "$tmux_socket" set-option -g @luni_epoch '%s'

      for width in 52 64 72 82 90 112 120 131 132 160; do
        tmux -L "$tmux_socket" resize-window -t check: -x "$width" -y 30
        for row in 0 1 2 3; do
          rendered=$(tmux -L "$tmux_socket" display-message -p -t check: "#{E:status-format[$row]}")
          printf '%s\t%s\t%s\n' "$width" "$row" "$rendered" >>"$tmux_render"
        done
      done

      if command -v python3 >/dev/null 2>&1; then
        python3 - "$tmux_render" <<'PY_RENDER'
import re
import sys
import unicodedata
from pathlib import Path

def cell_width(text: str) -> int:
    width = 0
    for char in text:
        if unicodedata.combining(char):
            continue
        width += 2 if unicodedata.east_asian_width(char) in {"W", "F"} else 1
    return width

edges = {0: ("╭", "╮"), 1: ("│", "│"), 2: ("│", "│"), 3: ("╰", "╯")}
errors = []
for raw in Path(sys.argv[1]).read_text(encoding="utf-8").splitlines():
    width_text, row_text, rendered = raw.split("\t", 2)
    expected = int(width_text)
    row = int(row_text)
    plain = re.sub(r"#\[[^]]*\]", "", rendered)
    actual = cell_width(plain)
    left, right = edges[row]
    if actual != expected:
        errors.append(f"width {expected} row {row}: rendered {actual} cells")
    if not plain.startswith(left) or not plain.endswith(right):
        errors.append(f"width {expected} row {row}: open frame edge")
    if row in {0, 3} and plain.count("─") < 4:
        errors.append(f"width {expected} row {row}: horizontal rail missing")
    if row == 0 and expected >= 132 and "JD " not in plain:
        errors.append(f"width {expected} row 0: Julian Date missing")
    if row == 0 and expected < 132 and "JD " in plain:
        errors.append(f"width {expected} row 0: Julian Date crossed responsive threshold")
    if row == 0 and expected < 82 and "◇" not in plain:
        errors.append(f"width {expected} row 0: narrow LUNI signal missing")
    if row == 0 and "TIME " not in plain:
        errors.append(f"width {expected} row 0: clock label changed semantic identity")
    if row == 0 and not re.search(r"[0-9]{2}:[0-9]{2}:[0-9]{2}", plain):
        errors.append(f"width {expected} row 0: current clock is missing seconds")
    if row == 1 and expected < 82 and "OBS CELL" not in plain:
        errors.append(f"width {expected} row 1: narrow pane identity missing")
    if row == 1 and expected < 82 and "INST " not in plain:
        errors.append(f"width {expected} row 1: INSTRUMENT abbreviation lost semantic identity")
    if row == 2 and expected < 82 and "EVID " not in plain:
        errors.append(f"width {expected} row 2: EVIDENCE abbreviation lost semantic identity")
    if row == 2 and expected < 82 and "EXIT 127 · ● READY" not in plain:
        errors.append(f"width {expected} row 2: narrow interaction status is ambiguous")
    if row == 3 and expected < 82 and "OP CH" not in plain:
        errors.append(f"width {expected} row 3: OPERATOR CHANNEL abbreviation lost semantic identity")
    if row == 3 and expected < 82 and "LOC ~/…/" not in plain:
        errors.append(f"width {expected} row 3: short LOC lost its coordinate anchor")
    if "#{" in plain:
        errors.append(f"width {expected} row {row}: unexpanded tmux format")
if errors:
    raise SystemExit("; ".join(errors))
PY_RENDER
      fi

      history_ready="luni-history-ready-$$"
      tmux -L "$tmux_socket" send-keys -t check: "i=1; while [ \$i -le 50 ]; do printf 'OLDER-%s\\n' \$i; i=\$((i+1)); done; sleep 2; i=1; while [ \$i -le 50 ]; do printf 'NEWER-%s\\n' \$i; i=\$((i+1)); done; tmux wait-for -S $history_ready" C-m
      tmux -L "$tmux_socket" wait-for "$history_ready"
      tmux -L "$tmux_socket" copy-mode -t check:

      # top_line_time is tmux's timestamp for the top visible scrollback row.
      # Prove that moving from the newer batch into the older batch changes the
      # source epoch and the derived six-decimal Julian Date.
      tmux -L "$tmux_socket" resize-window -t check: -x 132 -y 30
      tmux -L "$tmux_socket" send-keys -X -t check: history-bottom
      tmux -L "$tmux_socket" send-keys -X -N 5 -t check: scroll-up
      newer_epoch=$(tmux -L "$tmux_socket" display-message -p -t check: '#{top_line_time}')
      newer_clock=$(tmux -L "$tmux_socket" display-message -p -t check: '#{E:@luni_history_clock}')
      newer_archive=$(tmux -L "$tmux_socket" display-message -p -t check: '#{E:status-format[0]}')
      tmux -L "$tmux_socket" send-keys -X -t check: history-bottom
      tmux -L "$tmux_socket" send-keys -X -N 55 -t check: scroll-up
      older_epoch=$(tmux -L "$tmux_socket" display-message -p -t check: '#{top_line_time}')
      older_clock=$(tmux -L "$tmux_socket" display-message -p -t check: '#{E:@luni_history_clock}')
      older_archive=$(tmux -L "$tmux_socket" display-message -p -t check: '#{E:status-format[0]}')
      [ "$newer_epoch" -gt 0 ]
      [ "$older_epoch" -gt 0 ]
      [ "$older_epoch" -lt "$newer_epoch" ]
      [ "$older_clock" != "$newer_clock" ]
      printf '%s\n' "$newer_archive" | grep -Fq "$newer_clock"
      printf '%s\n' "$older_archive" | grep -Fq "$older_clock"
      [ "$older_archive" != "$newer_archive" ]

      for width in 52 64 66 82 112 132 160; do
        tmux -L "$tmux_socket" resize-window -t check: -x "$width" -y 30
        tmux -L "$tmux_socket" send-keys -X -t check: history-bottom
        tmux -L "$tmux_socket" send-keys -X -N 5 -t check: scroll-up
        [ "$(tmux -L "$tmux_socket" display-message -p -t check: '#{top_line_time}')" -gt 0 ]
        history_clock=$(tmux -L "$tmux_socket" display-message -p -t check: '#{E:@luni_history_clock}')
        archive_rendered=$(tmux -L "$tmux_socket" display-message -p -t check: '#{E:status-format[0]}')
        trace_rendered=$(tmux -L "$tmux_socket" display-message -p -t check: '#{E:status-format[2]}')
        [ "$(tmux -L "$tmux_socket" display-message -p -t check: '#{w:#{E:status-format[0]}}')" = "$width" ]
        [ "$(tmux -L "$tmux_socket" display-message -p -t check: '#{w:#{E:status-format[2]}}')" = "$width" ]
        printf '%s\n' "$archive_rendered" | grep -Eq '[0-9]{2}:[0-9]{2}'
        printf '%s\n' "$archive_rendered" | grep -Fq "$history_clock"
        printf '%s\n' "$archive_rendered" | grep -Eq '[0-9]{2}:[0-9]{2}:[0-9]{2}'
        if [ "$width" -ge 132 ]; then
          printf '%s\n' "$archive_rendered" | grep -Fq 'JD '
          printf '%s\n' "$archive_rendered" | grep -Fq 'TIME '
          printf '%s\n' "$archive_rendered" | grep -Eq '[0-9]{2}-[0-9]{2}'
        else
          ! printf '%s\n' "$archive_rendered" | grep -Fq 'JD '
          ! printf '%s\n' "$archive_rendered" | grep -Fq 'TIME '
        fi
        ! printf '%s\n' "$archive_rendered" | grep -Eq '[0-9]+/[0-9]+'
        printf '%s\n' "$trace_rendered" | grep -Eq '[0-9]+/[0-9]+'
        case "$width" in
          52|64|66)
            printf '%s\n' "$archive_rendered" | grep -Fq 'ARC '
            printf '%s\n' "$trace_rendered" | grep -Fq 'TRACE '
            ;;
          82)
            printf '%s\n' "$archive_rendered" | grep -Fq 'ARCH '
            printf '%s\n' "$trace_rendered" | grep -Fq 'TRACE '
            ;;
          *)
            printf '%s\n' "$archive_rendered" | grep -Fq 'ARCHIVE '
            printf '%s\n' "$trace_rendered" | grep -Fq 'MEMORY TRACE '
            ;;
        esac
      done

      # Exercise the configured 100000-line history limit without generating
      # a huge pane: replace the two native counters in a temporary render-only
      # fragment and verify the tight 52/64/66-column archive tiers still close.
      evidence_right=$(tmux -L "$tmux_socket" show-options -gv @luni_evidence_right)
      evidence_right_worst=$(printf '%s\n' "$evidence_right" | sed 's/#{copy_position_limit}/100000/g; s/#{copy_position}/100000/g')
      tmux -L "$tmux_socket" set-option -g @luni_evidence_right_worst "$evidence_right_worst"
      for width in 52 64 66 82 112; do
        tmux -L "$tmux_socket" resize-window -t check: -x "$width" -y 30
        worst_width=$(tmux -L "$tmux_socket" display-message -p -t check: '#{w:#{E:@luni_evidence_left}#{R: ,#{e|-:#{window_width},#{e|+:#{w:#{E:@luni_evidence_left}},#{w:#{E:@luni_evidence_right_worst}}}}}#{E:@luni_evidence_right_worst}}')
        [ "$worst_width" = "$width" ]
      done
      [ -z "$(tmux -L "$tmux_socket" show-options -gv copy-mode-position-format)" ]
      tmux -L "$tmux_socket" send-keys -X -t check: cancel

      # Test the upgrade sweep independently from native future cleanup.
      tmux -L "$tmux_socket" set-option -g destroy-unattached off
      tmux -L "$tmux_socket" new-session -d -s workcell-orphan
      tmux -L "$tmux_socket" new-session -d -s unrelated-session
      "$root/shell/luni-session-cleanup.sh" "$tmux_socket"
      ! tmux -L "$tmux_socket" has-session -t workcell-orphan 2>/dev/null
      tmux -L "$tmux_socket" has-session -t unrelated-session
      tmux -L "$tmux_socket" kill-session -t unrelated-session

      # New detached sessions inherit the native policy and disappear without
      # relying on a hook or future launcher sweep.
      tmux -L "$tmux_socket" source-file "$root/tmux/luni-dashboard.conf"
      tmux -L "$tmux_socket" new-session -d -s native-orphan 2>/dev/null || true
      ! tmux -L "$tmux_socket" has-session -t native-orphan 2>/dev/null
    } >"$tmux_log" 2>&1 || tmux_status=1
    if [ "$tmux_status" -eq 0 ]; then
      pass 'tmux native render for responsive four-row chamber and session lifecycle'
    elif grep -Fq 'Operation not permitted' "$tmux_log"; then
      warn 'tmux is installed but the current sandbox denied a validation socket; native parse skipped'
    else
      fail 'tmux native render or session lifecycle validation'
      sed -n '1,120p' "$tmux_log" >&2
    fi
    tmux -L "$tmux_socket" kill-server >/dev/null 2>&1 || true
    rm -f "$tmux_log" "$tmux_render"
  else
    warn 'tmux not installed in this environment; native fixed-dashboard parse skipped'
  fi

  ghostty_bin=''
  if command -v ghostty >/dev/null 2>&1; then
    ghostty_bin=$(command -v ghostty)
  elif [ -x /Applications/Ghostty.app/Contents/MacOS/ghostty ]; then
    ghostty_bin=/Applications/Ghostty.app/Contents/MacOS/ghostty
  fi
  if [ -n "$ghostty_bin" ]; then
    ghostty_log=$(mktemp "${TMPDIR:-/tmp}/luni-ghostty-validate.XXXXXX")
    ghostty_status=1
    ghostty_attempt=1
    while [ "$ghostty_attempt" -le 3 ]; do
      { "$ghostty_bin" +validate-config --config-file="$root/validate-all.ghostty"; } >"$ghostty_log" 2>&1
      ghostty_status=$?
      [ "$ghostty_status" -eq 0 ] && break
      # Ghostty 1.3.1's CLI crash reporter can terminate sporadically during
      # repeated headless invocations. Retry process crashes only; a normal
      # validation failure (status below 128) remains an immediate failure.
      [ "$ghostty_status" -lt 128 ] && break
      if [ "$ghostty_attempt" -lt 3 ]; then
        printf 'NOTE  Ghostty validator process crashed; retrying (%s/3)\n' "$ghostty_attempt"
      fi
      ghostty_attempt=$((ghostty_attempt + 1))
    done
    if [ "$ghostty_status" -eq 0 ]; then
      pass 'Ghostty native validation for universal, macOS, and Linux configs'
    else
      fail 'Ghostty native validation for combined package entry'
      sed '/^error: SentryInitFailed$/d' "$ghostty_log" >&2
    fi
    rm -f "$ghostty_log"
  else
    warn 'ghostty not installed in this environment; native Ghostty parse skipped'
  fi
fi

printf '\nSummary: %s passed, %s warnings, %s failed.\n' "$pass_count" "$warn_count" "$fail_count"
[ "$fail_count" -eq 0 ]
