#!/bin/sh
set -eu
exec "$(dirname -- "$0")/native_rebake.sh" "$@"
