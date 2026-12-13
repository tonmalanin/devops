#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 2 || -z $2 ]]; then
    echo "Usage: $0 LOG_FILE KEYWORD" >&2
    exit 1
fi
if [[ ! -f $1 || ! -r $1 ]]; then
    echo "Cannot read log: $1" >&2
    exit 1
fi
base=$(basename -- "$1")
errors="${base}.matches.txt"
count="${base}.count.txt"
if [[ $1 -ef $errors || $1 -ef $count ]]; then
    echo 'Output would overwrite input' >&2
    exit 1
fi
status=0
grep -F -- "$2" "$1" > "$errors" || status=$?
if (( status > 1 )); then exit "$status"; fi
wc -l < "$errors" | tr -d '[:blank:]' > "$count"
printf 'Matching lines: %s\nMatches: %s\nCount: %s\n' "$(cat "$count")" "$errors" "$count"
