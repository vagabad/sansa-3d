#!/usr/bin/env bash
cd "$(dirname "$0")/.." || exit 1
ok=0
for f in CLAUDE.md GEMINI.md; do
  grep -q 'AGENTS.md' "$f" 2>/dev/null || { echo "FAIL: $f 에 AGENTS.md 포인터 없음"; ok=1; }
done
for w in 논서 승인 '읽기 전용'; do
  grep -q "$w" AGENTS.md 2>/dev/null || { echo "FAIL: AGENTS.md 에 '$w' 없음"; ok=1; }
done
[ $ok = 0 ] && echo "PASS: rules"
exit $ok
