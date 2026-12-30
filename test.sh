#!/usr/bin/env bash
# Proves the alert works: healthy, one site down, and every site silent (a dead server).
set -u
cd "$(dirname "$0")"; here=$PWD; t=$(mktemp -d); cd "$t"; fail=0
python3 - <<'P' &
import socket,threading,http.server
s=socket.socket(); s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1); s.bind(("127.0.0.1",18081)); s.listen(200)  # accepts, never answers
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(500 if "bad" in self.path else 200); self.end_headers()
    def log_message(self,*a): pass
http.server.ThreadingHTTPServer(("127.0.0.1",18080),H).serve_forever()
P
srv=$!; trap 'kill $srv; rm -rf "$t"' EXIT; sleep 1; export NO_PROXY=127.0.0.1 MAX_TIME=3 RETRY_WAIT=1
ok() { if eval "$2"; then echo "pass: $1"; else echo "FAIL: $1"; fail=1; fi; }
echo http://127.0.0.1:18080/a > up; bash "$here/check.sh" up; rc=$?
ok "healthy site passes" '[[ $rc == 0 && ! -s down.txt ]]'
printf 'http://127.0.0.1:18080/a\nhttp://127.0.0.1:18080/bad' > one; bash "$here/check.sh" one; rc=$?
ok "one bad site is named, even without a final newline" '[[ $rc == 1 && $(cat down.txt) == "http://127.0.0.1:18080/bad (500)" ]]'
for i in $(seq 20); do echo "http://127.0.0.1:18081/$i"; done > dead; SECONDS=0; bash "$here/check.sh" dead; rc=$?
ok "20 silent sites are all reported, quickly (${SECONDS}s)" '[[ $rc == 1 && $(wc -l < down.txt) == 20 && $SECONDS -lt 20 ]]'
: > empty; bash "$here/check.sh" empty 2>/dev/null; rc=$?
ok "an empty list is a failure, not a pass" '[[ $rc == 1 ]]'
printf 'https://a/ (000)\nhttps://b/ (000)\nhttps://c/ certificate expires in 5 days\n' > d1
printf 'https://b/ (503)\nhttps://c/ certificate expires in 5 days\n' > d2
ok "only faults both machines saw are kept" '[[ $(bash "$here/agree.sh" d1 d2 | cut -d" " -f1 | tr "\n" " ") == "https://b/ https://c/ " ]]'
ok "a machine that never finished clears nothing" '[[ $(bash "$here/agree.sh" d1 missing | wc -l) == 3 ]]'
exit $fail
