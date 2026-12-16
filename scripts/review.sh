#!/usr/bin/env bash
# 사용: scripts/review.sh <id>   codex 결과는 gemini가, gemini 결과는 codex가 검토한다.
# 종료코드: 0 하나 이상 성공, 1 전원 실패, 2 입력 오류
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/lib.sh"
TASKS_DIR="${TASKS_DIR:-$ROOT/tasks}"
id=$1
valid_id "$id" || { echo "오류: 잘못된 id" >&2; exit 2; }
dir="$TASKS_DIR/$id"
[ -s "$dir/codex.out.md" ] || [ -s "$dir/gemini.out.md" ] || { echo "오류: 검토할 결과 없음" >&2; exit 2; }
ok=0; tried=0
review() { # <author> <reviewer>
  local src="$dir/$1.out.md" out="$dir/review.$1-by-$2.md" pf
  if [ ! -s "$src" ] || head -1 "$src" | grep -q '^실패:'; then
    keep_prev "$out"; echo "건너뜀: $1 결과가 없거나 실패" > "$out"; return 0
  fi
  pf=$(mktemp); tried=$((tried+1))
  { cat "$ROOT/AGENTS.md"; echo; echo "다음 결과를 위 규칙에 비추어 오류·근거 부족·경전과 다른 점을 지적하라."; echo; cat "$src"; } > "$pf"
  invoke_agent "$2" "$pf" "$out" && ok=$((ok+1)); rm -f "$pf"
}
review codex gemini
review gemini codex
[ $tried -eq 0 ] || [ $ok -gt 0 ]
