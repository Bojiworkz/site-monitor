#!/usr/bin/env bash
# Checks every address in sites.txt. Writes status.md and down.txt. Exits 1 if any site is down.
set -u
down=0; now=$(date -u +"%Y-%m-%d %H:%M UTC")
{ echo "# Site status, $now"; echo; echo "| Site | Result | Time | Certificate days left |"; echo "|---|---|---|---|"; } > status.md
: > down.txt
while read -r url; do
  [[ -z "$url" || "$url" == \#* ]] && continue
  code=000; t="?"
  for attempt in 1 2; do
    read -r code t < <(curl -s -L -m 20 -o /dev/null -w "%{http_code} %{time_total}" "$url" || echo "000 20")
    [[ "$code" =~ ^[23] ]] && break
    sleep 30
  done
  host=$(echo "$url" | sed -E 's#https?://([^/]+).*#\1#')
  end=$(echo | timeout 10 openssl s_client -servername "$host" -connect "$host:443" 2>/dev/null | openssl x509 -noout -enddate 2>/dev/null | cut -d= -f2)
  days="?"; [[ -n "$end" ]] && days=$(( ( $(date -d "$end" +%s) - $(date +%s) ) / 86400 ))
  if [[ "$code" =~ ^[23] ]]; then res="UP $code"; else res="**DOWN $code**"; down=1; echo "$url ($code)" >> down.txt; fi
  if [[ "$days" != "?" && "$days" -lt 10 ]]; then res="$res, **certificate expires in $days days**"; echo "$url certificate expires in $days days" >> down.txt; down=1; fi
  echo "| $url | $res | ${t}s | $days |" >> status.md
done < sites.txt
exit $down
