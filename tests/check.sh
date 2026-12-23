#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
files=(magic-keyboard scripts/*.sh tests/*.sh)
for file in "${files[@]}"; do bash -n "$file"; done
# Follow the entry point to check shared variables across sourced modules.
shellcheck -x -a magic-keyboard tests/*.sh
shfmt -d -i 2 -ci "${files[@]}"
./tests/privacy.sh
./tests/run.sh
