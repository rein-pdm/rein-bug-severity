#!/bin/sh
# Check the program, then walk each branch of main with fixed answers. The
# pre-push hook runs this too.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
RUN_CODE=${CLAUDE_CODE_SESSION_ID:-$(date -u +%Y%m%dT%H%M%SZ)-$$}
stop() { # stop <what failed and how to fix it>
  echo "$1 Then run this again. If the pre-push hook ran it, nothing was" \
    "pushed: push again. Run code: $RUN_CODE"
  exit 1
}
for tool in "rein https://github.com/tupe12334/rein" "jq https://jqlang.org"; do
  command -v "${tool%% *}" >/dev/null ||
    stop "The tests need ${tool%% *}, and it is not installed. Install it from ${tool#* }."
done
rein check "$root" || stop "rein check found the errors above. Fix them."
fails=0
walk() { # walk <name> <severity> <evidence> <read,wrong,workaround,narrow> [production,factory,ran]
  # shellcheck disable=SC2046
  bug=$(printf '{"read":%s,"wrong":%s,"workaround":%s,"narrow":%s,"summary":"S"}' $(echo "$4" | tr , ' '))
  name=$1 want="$2 $3"
  set -- --answer "main.bug=$bug" ${5:+"$5"}
  if [ $# = 3 ]; then
    # shellcheck disable=SC2046
    check=$(printf '{"production":%s,"factory":%s,"ran":%s,"command":"C","output":"O"}' $(echo "$3" | tr , ' '))
    set -- --answer "main.bug=$bug" --answer "main.check=$check"
  fi
  out=$(rein step "$root/main.rein" --input repo=R --input subject=T "$@" --json 2>&1) || true
  # A jq error lands in $got, so the FAIL line shows it.
  got=$(printf '%s' "$out" | jq -r 'select(.kind == "done")
    | .instruction | fromjson | "\(.severity) \(.evidence)"' 2>&1) || true
  if [ "$got" = "$want" ]; then
    echo "ok: $name"
  else
    echo "FAIL: $name: want '$want', got '$got'. Run code: $RUN_CODE. rein said: $out"
    fails=$((fails + 1))
  fi
}
ran="; ran: C; output: O"
walk "unreadable subject" major "not checked: S" false,false,false,false
walk "no wrong behaviour is patch, with no check" patch S true,false,false,false
walk "shown in production" critical "production: S$ran" true,true,true,true true,false,true
walk "blocks the factory" critical "factory: S$ran" true,true,true,true false,true,true
walk "a production guess is not critical" major S true,true,false,false true,false,false
walk "a factory guess is not critical" major S true,true,false,false false,true,false
walk "a workaround" minor S true,true,true,false false,false,true
walk "a narrow case" minor S true,true,false,true false,false,true
walk "no easy workaround" major S true,true,false,false false,false,true
[ "$fails" = 0 ] ||
  stop "$fails severity checks failed. Fix the program or the check."
