#!/usr/bin/env bash
# 모든 tests/test_*.sh 를 순서대로 실행한다. 하나라도 실패하면 비정상 종료.
cd "$(dirname "$0")/.." || exit 1
fail=0
for t in tests/test_*.sh; do
  echo "== $t"
  bash "$t" || fail=1
done
exit $fail
