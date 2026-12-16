#!/usr/bin/env bash
cd "$(dirname "$0")/.." || exit 1
ROOT=$PWD
setup() { T=$(mktemp -d); export TASKS_DIR=$T FAKE_CALL_LOG=$T/calls.log; unset FAKE_CODEX_MODE FAKE_GEMINI_MODE CONDUCT_TIMEOUT
  mkdir -p "$T/t1"; echo "안건" > "$T/t1/brief.md"; PATH="$ROOT/tests/fakes:$PATH"; }
check() { if eval "$2"; then echo "PASS: $1"; else echo "FAIL: $1"; return 1; fi; }
f=0
( setup; bash scripts/conduct.sh t1; bash scripts/review.sh t1; rc=$?
  check review_pairs "[ $rc = 0 ] && grep -q '응답:' $T/t1/review.codex-by-gemini.md && grep -q '응답:' $T/t1/review.gemini-by-codex.md" ) || f=1
( setup; bash scripts/conduct.sh t1; echo "실패: 미설치" > "$T/t1/codex.out.md"; bash scripts/review.sh t1
  check skip_failed_source "head -1 $T/t1/review.codex-by-gemini.md | grep -q '^건너뜀:'" ) || f=1
( setup; bash scripts/review.sh t1; rc=$?
  check no_outputs "[ $rc = 2 ]" ) || f=1
( setup; bash scripts/conduct.sh t1; export FAKE_CODEX_MODE=fail FAKE_GEMINI_MODE=fail; bash scripts/review.sh t1; rc=$?
  check all_reviews_fail "[ $rc = 1 ]" ) || f=1
exit $f
