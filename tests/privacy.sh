#!/usr/bin/env bash
# Scan publishable text. Do not echo matching lines containing private data.
set -euo pipefail
cd "$(dirname "$0")/.."
pattern='([[:xdigit:]]{2}[:-]){5}[[:xdigit:]]{2}|/(home|Users)/[^/[:space:]]+|serial([ _-]?number)?[=:][[:space:]]*[[:alnum:]-]{5,}|[[:alnum:]_.+-]+@[[:alnum:].-]+\.[[:alpha:]]+'
failed=false
while IFS= read -r -d '' file; do
  [[ -f $file && ! -L $file ]] || continue
  if grep -Eiq "$pattern" -- "$file"; then
    printf 'Possible identifier in %q\n' "$file" >&2
    failed=true
  fi
done < <(git ls-files -co --exclude-standard -z)
if $failed; then exit 1; fi
echo 'Privacy patterns checked.'
