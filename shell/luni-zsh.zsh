# Astreo / LUNI interactive Zsh layer · 2.5.4
# Sourced at the END of ~/.zshrc by install-shell.sh.
# It styles command structure while leaving ordinary positional arguments quiet.

[[ -o interactive ]] || return 0

# Let comments be entered interactively and highlighted correctly.
setopt INTERACTIVE_COMMENTS

# Avoid expensive repaint work on pathological multi-kilobyte command lines.
typeset -g ZSH_HIGHLIGHT_MAXLENGTH=2048

# zsh-syntax-highlighting reads these styles on source and consults the same
# associative array afterward, so the profile also works if a framework loaded
# the plugin earlier.
typeset -gA ZSH_HIGHLIGHT_STYLES

# Neutral baseline: ordinary positional arguments keep Ghostty's foreground.
ZSH_HIGHLIGHT_STYLES[default]='none'

# Command position: observation/data cyan with a stronger alias distinction.
ZSH_HIGHLIGHT_STYLES[command]='fg=cyan,bold'
ZSH_HIGHLIGHT_STYLES[hashed-command]='fg=cyan,bold'
ZSH_HIGHLIGHT_STYLES[arg0]='fg=cyan,bold'
ZSH_HIGHLIGHT_STYLES[builtin]='fg=cyan'
ZSH_HIGHLIGHT_STYLES[function]='fg=cyan,bold'
ZSH_HIGHLIGHT_STYLES[alias]='fg=blue,bold'
ZSH_HIGHLIGHT_STYLES[suffix-alias]='fg=blue,bold'
ZSH_HIGHLIGHT_STYLES[global-alias]='fg=blue'
ZSH_HIGHLIGHT_STYLES[precommand]='fg=blue'
ZSH_HIGHLIGHT_STYLES[reserved-word]='fg=magenta,bold'
ZSH_HIGHLIGHT_STYLES[autodirectory]='fg=cyan,underline'

# Options are deliberately quieter than the command and positional arguments.
# Example: python train.py --config config.toml -v
ZSH_HIGHLIGHT_STYLES[single-hyphen-option]='fg=bright-black'
ZSH_HIGHLIGHT_STYLES[double-hyphen-option]='fg=bright-black'

# Paths and filenames remain neutral; separators receive only a faint scaffold.
ZSH_HIGHLIGHT_STYLES[path]='none'
ZSH_HIGHLIGHT_STYLES[path_prefix]='none'
ZSH_HIGHLIGHT_STYLES[path_pathseparator]='fg=bright-black'
ZSH_HIGHLIGHT_STYLES[path_prefix_pathseparator]='fg=bright-black'

# Strings: restrained engineering green. Unclosed forms become explicit faults.
ZSH_HIGHLIGHT_STYLES[single-quoted-argument]='fg=green'
ZSH_HIGHLIGHT_STYLES[single-quoted-argument-unclosed]='fg=red,bold'
ZSH_HIGHLIGHT_STYLES[double-quoted-argument]='fg=green'
ZSH_HIGHLIGHT_STYLES[double-quoted-argument-unclosed]='fg=red,bold'
ZSH_HIGHLIGHT_STYLES[dollar-quoted-argument]='fg=green'
ZSH_HIGHLIGHT_STYLES[dollar-quoted-argument-unclosed]='fg=red,bold'
ZSH_HIGHLIGHT_STYLES[rc-quote]='fg=green'
ZSH_HIGHLIGHT_STYLES[dollar-double-quoted-argument]='fg=yellow'
ZSH_HIGHLIGHT_STYLES[back-double-quoted-argument]='fg=yellow'
ZSH_HIGHLIGHT_STYLES[back-dollar-quoted-argument]='fg=yellow'
ZSH_HIGHLIGHT_STYLES[back-quoted-argument]='fg=magenta'
ZSH_HIGHLIGHT_STYLES[back-quoted-argument-unclosed]='fg=red,bold'
ZSH_HIGHLIGHT_STYLES[back-quoted-argument-delimiter]='fg=bright-black'

# Structured shell syntax receives low-volume semantic accents.
ZSH_HIGHLIGHT_STYLES[assign]='fg=yellow'
ZSH_HIGHLIGHT_STYLES[redirection]='fg=magenta'
ZSH_HIGHLIGHT_STYLES[named-fd]='fg=yellow'
ZSH_HIGHLIGHT_STYLES[numeric-fd]='fg=yellow'
ZSH_HIGHLIGHT_STYLES[commandseparator]='fg=bright-black,bold'
ZSH_HIGHLIGHT_STYLES[globbing]='fg=blue'
ZSH_HIGHLIGHT_STYLES[history-expansion]='fg=yellow'
ZSH_HIGHLIGHT_STYLES[arithmetic-expansion]='fg=yellow'

# Substitutions use violet for the payload and a dim delimiter, making nested
# commands visible without turning the whole input line into a color strip.
ZSH_HIGHLIGHT_STYLES[command-substitution]='fg=magenta'
ZSH_HIGHLIGHT_STYLES[command-substitution-unquoted]='fg=magenta'
ZSH_HIGHLIGHT_STYLES[command-substitution-quoted]='fg=magenta'
ZSH_HIGHLIGHT_STYLES[command-substitution-delimiter]='fg=bright-black'
ZSH_HIGHLIGHT_STYLES[command-substitution-delimiter-unquoted]='fg=bright-black'
ZSH_HIGHLIGHT_STYLES[command-substitution-delimiter-quoted]='fg=bright-black'
ZSH_HIGHLIGHT_STYLES[process-substitution]='fg=magenta'
ZSH_HIGHLIGHT_STYLES[process-substitution-delimiter]='fg=bright-black'

ZSH_HIGHLIGHT_STYLES[comment]='fg=bright-black,italic'
ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=red,bold'

# Do not source the plugin twice when Oh My Zsh, Zinit, Antidote, etc. already
# initialized it. Updating the styles above is sufficient in that case.
if (( ! ${+functions[_zsh_highlight]} )); then
  typeset -g _LUNI_ZSH_SYNTAX_FILE=''
  for _luni_candidate in \
    /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
    /usr/local/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
    /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
    /usr/local/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
  do
    if [[ -r "$_luni_candidate" ]]; then
      _LUNI_ZSH_SYNTAX_FILE="$_luni_candidate"
      break
    fi
  done
  unset _luni_candidate

  if [[ -n "$_LUNI_ZSH_SYNTAX_FILE" ]]; then
    # This must remain the final plugin initialization in ~/.zshrc.
    source "$_LUNI_ZSH_SYNTAX_FILE"
  fi
fi
