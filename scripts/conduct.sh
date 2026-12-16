#!/usr/bin/env bash
# 사용: scripts/conduct.sh <id>   종료코드: 0 하나 이상 성공, 1 전원 실패, 2 입력 오류
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/lib.sh"
TASKS_DIR="${TASKS_DIR:-$ROOT/tasks}"
id=$1
valid_id "$id" || { echo "오류: 잘못된 id" >&2; exit 2; }
dir="$TASKS_DIR/$id"
[ -s "$dir/brief.md" ] || { echo "오류: $dir/brief.md 없음 또는 비어 있음" >&2; exit 2; }
pf=$(mktemp); trap 'rm -f "$pf"' EXIT
{ cat "$ROOT/AGENTS.md"; echo; cat "$dir/brief.md"; } > "$pf"
ok=0
for a in codex gemini; do
  invoke_agent "$a" "$pf" "$dir/$a.out.md" && ok=$((ok+1)) || echo "실패: $a ($(head -1 "$dir/$a.out.md"))" >&2
done
[ $ok -gt 0 ]
