#!/usr/bin/env bash
# 공통 함수. 에이전트 호출 명령은 이 파일의 invoke_agent 한 곳에만 둔다.
# 플래그는 설치된 CLI 버전에서 `codex exec --help`, `gemini --help`로 확인할 것.

CONDUCT_TIMEOUT="${CONDUCT_TIMEOUT:-300}"

# valid_id <id>: 장부 폴더 밖으로 나가지 못하게 id 형식을 제한한다.
valid_id() { [[ "$1" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ && "$1" != *..* ]]; }

# keep_prev <file>: 기존 결과가 있으면 .prev 로 보존한다.
keep_prev() { [ -f "$1" ] && mv -f "$1" "$1.prev"; return 0; }

# invoke_agent <codex|gemini> <prompt-file> <out-file>
# 성공 0. 실패하면 out-file 첫 줄에 "실패: <사유>"를 쓰고 1을 돌려준다.
invoke_agent() {
  local name=$1 promptfile=$2 out=$3 prompt rc
  keep_prev "$out"
  if ! command -v "$name" >/dev/null 2>&1; then
    echo "실패: 미설치" > "$out"; return 1
  fi
  prompt=$(cat "$promptfile")
  case $name in
    codex)  timeout "$CONDUCT_TIMEOUT" codex exec --sandbox read-only "$prompt" > "$out.tmp" 2> "$out.err" ;;
    gemini) timeout "$CONDUCT_TIMEOUT" gemini -p "$prompt" > "$out.tmp" 2> "$out.err" ;;
  esac
  rc=$?
  if [ $rc = 0 ]; then mv "$out.tmp" "$out"; rm -f "$out.err"; return 0; fi
  if [ $rc = 124 ]; then echo "실패: 시간초과" > "$out"
  else { echo "실패: 종료코드 $rc"; head -c 2000 "$out.err"; } > "$out"; fi
  rm -f "$out.tmp" "$out.err"; return 1
}
