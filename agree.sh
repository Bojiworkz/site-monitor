#!/usr/bin/env bash
# Usage: agree.sh first.txt second.txt ...   Prints the faults every machine saw.
# A file that is missing means that machine never finished, so it cannot clear anything.
set -u
key() { awk '{print $1, ($2=="certificate" ? "certificate" : "down")}' "$1" | sort -u; }
first=$1; shift
while IFS= read -r line; do
  k=$(key <(echo "$line")); keep=1
  for f in "$@"; do [[ -f "$f" ]] || continue; key "$f" | grep -qxF "$k" || keep=0; done
  [[ "$keep" == 1 ]] && echo "$line"
done < "$first"
exit 0
