#!/usr/bin/env bash
cd "$(dirname "$0")/.." || exit 1
ROOT=$PWD; fails=0
setup() { T=$(mktemp -d); export TASKS_DIR=$T FAKE_CALL_LOG=$T/calls.log; unset FAKE_CODEX_MODE FAKE_GEMINI_MODE CONDUCT_TIMEOUT
  mkdir -p "$T/t1"; echo "안건: 사성제를 설명하라" > "$T/t1/brief.md"; PATH="$ROOT/tests/fakes:$PATH"; }
check() { if eval "$2"; then echo "PASS: $1"; else echo "FAIL: $1"; return 1; fi; }
run() ( setup; "$@" )

( setup; bash scripts/conduct.sh t1; rc=$?
  check both_ok "[ $rc = 0 ] && grep -q '응답:' $T/t1/codex.out.md && grep -q '응답:' $T/t1/gemini.out.md" ) || fails=1
( setup; export FAKE_CODEX_MODE=fail; bash scripts/conduct.sh t1; rc=$?
  check one_fails "[ $rc = 0 ] && head -1 $T/t1/codex.out.md | grep -q '^실패:' && grep -q '응답:' $T/t1/gemini.out.md" ) || fails=1
( setup; export FAKE_CODEX_MODE=fail FAKE_GEMINI_MODE=fail; bash scripts/conduct.sh t1; rc=$?
  check all_fail "[ $rc = 1 ]" ) || fails=1
( setup; rm "$T/t1/brief.md"; bash scripts/conduct.sh t1; rc=$?
  check missing_brief "[ $rc = 2 ] && [ ! -s $T/calls.log ]" ) || fails=1
( setup; : > "$T/t1/brief.md"; bash scripts/conduct.sh t1; rc=$?
  check empty_brief "[ $rc = 2 ] && [ ! -s $T/calls.log ]" ) || fails=1
( setup; bash scripts/conduct.sh ../x; rc=$?
  check path_traversal "[ $rc = 2 ]" ) || fails=1
( setup; mkdir -p "$T/bin"; ln -s "$ROOT/tests/fakes/gemini" "$T/bin/gemini"
  PATH="$T/bin:/usr/bin:/bin" bash scripts/conduct.sh t1; rc=$?
  check not_installed "[ $rc = 0 ] && grep -q '^실패: 미설치' $T/t1/codex.out.md" ) || fails=1
( setup; export FAKE_CODEX_MODE=hang CONDUCT_TIMEOUT=1; bash scripts/conduct.sh t1; rc=$?
  check timeout "[ $rc = 0 ] && grep -q '^실패: 시간초과' $T/t1/codex.out.md" ) || fails=1
( setup; bash scripts/conduct.sh t1; bash scripts/conduct.sh t1
  check preserve_prev "[ -f $T/t1/codex.out.md.prev ]" ) || fails=1
exit $fails
