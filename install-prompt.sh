#!/usr/bin/env sh
# Compatibility wrapper retained from 2.1/2.2.
exec "$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)/install-shell.sh" "$@"
