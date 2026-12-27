#!/usr/bin/env bash
# Preserve the DUB command's failure status and reject this packaging warning.
set -euo pipefail
log=$(mktemp)
trap 'rm -f "$log"' EXIT
"$@" 2>&1 | tee "$log"
if grep -Eq "must be referenced using the path to (its|it's) (base|parent) package" "$log"; then
    echo "Invalid DUB subpackage path reference" >&2
    exit 1
fi
