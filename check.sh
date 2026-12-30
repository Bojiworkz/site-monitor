#!/usr/bin/env bash
# Checks every address in the sites file, all at the same time. Writes status.md and down.txt.
# Exits 1 if any site is down. Checking them together matters: one at a time, a dead server
# took longer than the job was allowed, so the job was killed before it could alert anyone.
set -u
sites="${1:-sites.txt}"; max="${MAX_TIME:-20}"; wait="${RETRY_WAIT:-30}"
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT

check_one() { # number, address
  local n=$1 url=$2 code=000 t="?" host port end days="?" res
  for attempt in 1 2; do
    read -r code t < <(curl -s -L -m "$max" -o /dev/null -w "%{http_code} %{time_total}\n" "$url")
    [[ "$code" =~ ^[23] ]] && break
    [[ "$attempt" == 1 ]] && sleep "$wait"
  done
  if [[ "$code" =~ ^[23] ]]; then res="UP $code"; else res="**DOWN $code**"; echo "$url ($code)" >> "$work/$n.down"; fi
  if [[ "$url" == https://* ]]; then
    host=$(echo "$url" | sed -E 's#https://([^/:]+).*#\1#'); port=443
    end=$(echo | timeout 10 openssl s_client -servername "$host" -connect "$host:$port" 2>/dev/null | openssl x509 -noout -enddate 2>/dev/null | cut -d= -f2)
    [[ -n "$end" ]] && days=$(( ( $(date -d "$end" +%s) - $(date +%s) ) / 86400 ))
  fi
  if [[ "$days" != "?" && "$days" -lt 10 ]]; then res="$res, **certificate expires in $days days**"; echo "$url certificate expires in $days days" >> "$work/$n.down"; fi
  echo "| $url | $res | ${t}s | $days |" > "$work/$n.row"
}

n=1000
while read -r url || [[ -n "$url" ]]; do
  [[ -z "$url" || "$url" == \#* ]] && continue
  n=$((n+1)); check_one "$n" "$url" < /dev/null &
done < "$sites"
wait
[[ "$n" -gt 1000 ]] || { echo "No addresses in $sites" >&2; exit 1; }

{ echo "# Site status, $(date -u +'%Y-%m-%d %H:%M UTC')"; echo; echo "| Site | Result | Time | Certificate days left |"; echo "|---|---|---|---|"; cat "$work"/*.row; } > status.md
cat "$work"/*.down > down.txt 2>/dev/null
[[ ! -s down.txt ]]
