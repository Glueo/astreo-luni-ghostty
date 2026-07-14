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

printf 'Astreo / LUNI Ghostty 2.6.1 self-check\n'
printf 'Package: %s\n\n' "$root"

# POSIX shell syntax for every installer/diagnostic script.
shell_failed=0
for script in "$root"/*.sh; do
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

light_bg = theme_values.get("Astreo LUNI Light", {}).get("background")
dark_bg = theme_values.get("Astreo LUNI Dark", {}).get("background")
if light_bg and luminance(light_bg) < 0.72:
    errors.append("light theme background is not a ceramic/off-white surface")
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
dashboard_tmux = (root / "tmux/luni-dashboard.conf").read_text(encoding="utf-8")
for token in ("-L astreo-luni", "TERM_PROGRAM:-} == ghostty", "TMUX_PANE", "@luni_workcell", 'new-session -s "workcell-$_luni_tty_id-$$"'):
    if token not in dashboard_zsh:
        errors.append(f"fixed-dashboard bridge missing isolation/state token {token}")
for token in (
    "set -g status 3", "set -g status-position top", "status-format[0]",
    "status-format[1]", "status-format[2]", "@luni_runtime_head", "@luni_vcs_branch",
    "@luni_exit", "@luni_signal", "● READY", "EXIT #{@luni_exit}", "client_width",
    "window_panes", "MEMORY TRACE", "CODEX LINK", "CLAUDE LINK", "pane_current_command",
    "width=34%", "width=40%", "width=26%", "width=88%", "width=12%",
    "╭─", "─╮", "│", "╰─", "─╯",
):
    if token not in dashboard_tmux:
        errors.append(f"tmux dashboard missing fixed-status token {token}")
if "colour10" not in dashboard_tmux or "colour14" not in dashboard_tmux:
    errors.append("tmux dashboard is not using theme-adaptive ANSI semantic colours")
if "#{hook_session}" not in dashboard_tmux:
    errors.append("tmux dashboard does not use the explicit hook session target")
if re.search(r"^[^#\n]*kill-session -t #\{session_id\}", dashboard_tmux, re.MULTILINE):
    errors.append("tmux dashboard retains the unsafe empty-target detach hook")
if "new-session -A" in dashboard_zsh:
    errors.append("fixed-dashboard launcher may reattach a stale copy-mode session")
for token in ("#{=/72/…:@luni_loc_full}", "#{=/52/…:@luni_loc_medium}", "#{=/32/…:@luni_loc_short}"):
    if token not in dashboard_tmux:
        errors.append(f"tmux dashboard missing responsive LOC form {token}")
for token in ("ASTREO // DEEP-SPACE SYSTEMS", "LOC ", "LOCAL WORKCELL", "VCS ", "align=centre", "align=right"):
    if token not in dashboard_tmux:
        errors.append(f"tmux dashboard missing responsive-layout token {token}")
if "align=absolute-centre" in dashboard_tmux or "fill=─" in dashboard_tmux:
    errors.append("tmux dashboard uses a style value outside the documented status-format syntax")
if "_LUNI_RUNTIME_CACHE_KEY" not in dashboard_zsh or "_LUNI_RUNTIME_CACHE_TOOLS" not in dashboard_zsh:
    errors.append("fixed-dashboard runtime version detection is not cached")
for token in ("_LUNI_PROJECT_IS_GIT", "@luni_loc_full", "@luni_loc_medium", "@luni_loc_short", "@luni_signal"):
    if token not in dashboard_zsh:
        errors.append(f"fixed-dashboard bridge missing location/signal token {token}")
field_guide = (root / "STATUS-FIELDS.md").read_text(encoding="utf-8")
for token in ("LOC", "VCS STANDBY", "CELL 1", "MEMORY TRACE", "EXIT 127", "CONT", "CODEX LINK", "CLAUDE LINK"):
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
copy_pos = shell_install_text.find('cp "$prompt_src"')
if marker_pos < 0 or copy_pos < 0 or marker_pos > copy_pos:
    errors.append("shell marker validation does not occur before configuration copies")
for token in (
    "--fixed-dashboard", "prompt/starship.fixed.toml", "missing=\"$missing tmux\"",
    "starship.classic.toml", "_LUNI_USE_FIXED_PROMPT", "*/astreo-luni",
    "installed_ghostty_workflow", "LUNI // Export Session Log", "send-keys -X cancel",
    "Astreo / LUNI cwd guard", "/bin/pwd -P", "profile_body",
):
    if token not in shell_install_text:
        errors.append(f"shell installer missing fixed-dashboard integration token {token}")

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
  if command -v zsh >/dev/null 2>&1; then
    if zsh -n "$root/shell/luni-zsh.zsh" >/dev/null 2>&1 && zsh -n "$root/shell/luni-dashboard.zsh" >/dev/null 2>&1; then
      pass 'Zsh native syntax parse for syntax and fixed-dashboard layers'
    else
      fail 'Zsh native syntax parse'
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
    tmux_status=1
    if { tmux -L "$tmux_socket" -f /dev/null new-session -d -s check \
      && tmux -L "$tmux_socket" source-file "$root/tmux/luni-dashboard.conf" \
      && tmux -L "$tmux_socket" resize-window -t check: -x 120 -y 30 \
      && tmux -L "$tmux_socket" display-message -p -t check: '#{E:status-format[0]}' \
      && tmux -L "$tmux_socket" display-message -p -t check: '#{E:status-format[1]}' \
      && tmux -L "$tmux_socket" display-message -p -t check: '#{E:status-format[2]}' \
      && [ "$(tmux -L "$tmux_socket" show-options -gv status 2>/dev/null)" = "3" ] \
      && [ "$(tmux -L "$tmux_socket" show-options -gv status-position 2>/dev/null)" = "top" ]; } >"$tmux_log" 2>&1; then
      tmux_status=0
    fi
    if [ "$tmux_status" -eq 0 ]; then
      pass 'tmux native parse for three-row fixed dashboard'
    elif grep -Fq 'Operation not permitted' "$tmux_log"; then
      warn 'tmux is installed but the current sandbox denied a validation socket; native parse skipped'
    else
      fail 'tmux native parse for fixed dashboard'
      sed -n '1,80p' "$tmux_log" >&2
    fi
    tmux -L "$tmux_socket" kill-server >/dev/null 2>&1 || true
    rm -f "$tmux_log"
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
