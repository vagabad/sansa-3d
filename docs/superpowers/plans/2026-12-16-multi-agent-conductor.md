# 멀티 에이전트 지휘 체계 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 안건 파일 하나로 Codex와 Gemini CLI를 호출하고, 교차 검토를 거쳐 Claude가 종합할 수 있는 bash 지휘 체계를 만든다.

**Architecture:** `tasks/<id>/` 폴더가 장부다. `scripts/conduct.sh`가 brief를 각 CLI에 넘겨 결과 파일을 저장하고, `scripts/review.sh`가 결과를 다른 에이전트에 넘겨 검토문을 저장한다. 종합(`report.md`)은 지휘자인 Claude가 장부를 읽어 쓴다.

**Tech Stack:** bash, `codex exec`, `gemini -p`, 테스트는 PATH 앞에 둔 가짜 CLI.

**Spec:** `docs/superpowers/specs/2026-12-16-multi-agent-conductor-design.md`

## Global Constraints

- 지휘자는 사용자 컴퓨터에서 실행한다. 이 컨테이너에는 `codex`, `gemini`가 없다.
- Codex 호출은 `codex exec`, Gemini 호출은 `gemini -p`.
- Antigravity는 1단계에서 Gemini CLI로 대리한다.
- 파일 규칙: `tasks/<id>/brief.md`, `<agent>.out.md`, `report.md`. agent는 `claude`, `codex`, `gemini`.
- 한 에이전트가 실패해도 나머지는 계속 실행하고 실패를 기록한다.
- 에이전트는 쓰기 금지(읽기 전용) 모드로 호출한다. 삭제·배포·병합은 사용자 승인 뒤.
- `AGENTS.md`가 공통 규칙 원본이며 `CLAUDE.md`, `GEMINI.md`는 이를 가리킨다.

## Review Focus

- brief.md가 없거나 비어 있음 → 즉시 오류 종료, 아무 CLI도 호출하지 않음.
- `<id>`에 `../` 포함 → 거부(장부 폴더 밖 접근 금지).
- CLI가 설치돼 있지 않음 → 해당 에이전트만 "실패: 미설치"로 기록하고 계속.
- CLI가 멈춤 → 타임아웃(기본 300초, `CONDUCT_TIMEOUT`)으로 끊고 실패 기록.
- 이미 결과 파일이 있음 → 덮어쓰지 않고 `.prev`로 보존.

## 파일 구조

- `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`: 공통 규칙과 포인터
- `scripts/conduct.sh`: 안건 배분과 결과 수집
- `scripts/review.sh`: 교차 검토
- `tests/run.sh`, `tests/fakes/{codex,gemini}`: 테스트 실행기와 가짜 CLI
- `tasks/.gitkeep`

### Task 1: 공통 규칙 파일

**Files:**
- Create: `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `tasks/.gitkeep`, `tests/run.sh`
- Test: `tests/run.sh`

**Interfaces:**
- Produces: `tests/run.sh` — 인자 없이 실행하면 모든 `tests/test_*.sh`를 순서대로 돌려 하나라도 실패하면 비정상 종료.

- [ ] **Step 1: 실패하는 테스트 작성** — `tests/test_rules.sh`: `CLAUDE.md`와 `GEMINI.md`가 각각 문자열 `AGENTS.md`를 포함하고, `AGENTS.md`가 `논서`, `승인`, `읽기 전용` 세 단어를 포함하는지 grep으로 검사.
- [ ] **Step 2: 실행해 실패 확인** — `bash tests/run.sh` → FAIL(파일 없음).
- [ ] **Step 3: 구현** — `AGENTS.md`에 규칙 5개: 경전·율장 근거 우선 / 아비달마·청정도론 등 논서 제외 / 경전과 다르면 지적하고 교정 / 읽기 전용 호출 원칙 / 삭제·배포·병합은 사용자 승인 필요. 나머지 두 파일은 "공통 규칙은 AGENTS.md를 따른다"로 시작하는 짧은 포인터. `tests/run.sh`는 `set -e` 반복 실행기.
- [ ] **Step 4: 통과 확인** — `bash tests/run.sh` → PASS.
- [ ] **Step 5: 커밋** — `git add AGENTS.md CLAUDE.md GEMINI.md tasks tests && git commit -m "공통 규칙 파일 추가"`

### Task 2: 지휘 스크립트

**Files:**
- Create: `scripts/conduct.sh`, `tests/fakes/codex`, `tests/fakes/gemini`, `tests/test_conduct.sh`

**Interfaces:**
- Consumes: Task 1의 `tests/run.sh`.
- Produces: `scripts/conduct.sh <id>` — 종료코드 0이면 적어도 하나 성공, 2면 입력 오류, 1이면 전원 실패. 결과는 `tasks/<id>/codex.out.md`, `gemini.out.md`. 실패 시 그 파일 첫 줄이 `실패: <사유>`. 환경변수 `TASKS_DIR`(기본 `tasks`), `CONDUCT_TIMEOUT`(기본 300).
- 가짜 CLI: 인자에서 프롬프트를 받아 `FAKE_<NAME>_MODE`가 `ok`면 `응답:<프롬프트 첫 줄>` 출력, `fail`이면 종료코드 3, `hang`이면 sleep 600.

- [ ] **Step 1: 실패하는 테스트 작성** — `tests/test_conduct.sh`에 케이스: `test_both_ok`(두 out 파일 생성, 내용에 `응답:` 포함, 종료 0), `test_one_fails`(codex fail → codex.out.md 첫 줄 `실패:`, gemini 정상, 종료 0), `test_all_fail`(종료 1), `test_missing_brief`(종료 2, 가짜 CLI 호출 흔적 없음), `test_path_traversal`(`../x` → 종료 2), `test_not_installed`(PATH에서 codex 제거 → `실패: 미설치`), `test_timeout`(`CONDUCT_TIMEOUT=1`, hang → `실패: 시간초과`), `test_preserve_prev`(두 번 실행하면 `.prev` 존재). 가짜 CLI는 PATH 앞에 둔다.
- [ ] **Step 2: 실행해 실패 확인** — `bash tests/run.sh` → FAIL(스크립트 없음).
- [ ] **Step 3: 구현** — `scripts/conduct.sh`. 각 에이전트 호출 명령은 한 곳(함수 `invoke_agent <name> <prompt-file>`)에만 둔다: codex는 `codex exec --sandbox read-only "$prompt"`, gemini는 `gemini -p "$prompt"`(자동 승인 옵션 금지). 프롬프트는 `AGENTS.md` 내용 + brief.md. `timeout "$CONDUCT_TIMEOUT"`으로 감싼다. 플래그가 설치된 CLI 버전에서 유효한지 사용자 컴퓨터에서 `codex exec --help`, `gemini --help`로 확인하고 다르면 이 함수만 고친다.
- [ ] **Step 4: 통과 확인** — `bash tests/run.sh` → 모든 케이스 PASS.
- [ ] **Step 5: 커밋** — `git add scripts tests && git commit -m "지휘 스크립트 추가"`

### Task 3: 교차 검토와 종합 안내

**Files:**
- Create: `scripts/review.sh`, `tests/test_review.sh`
- Modify: `AGENTS.md` (지휘자용 종합 절차 한 단락 추가)

**Interfaces:**
- Consumes: Task 2의 `<agent>.out.md` 규칙과 `invoke_agent` 함수(같은 파일을 `source`하지 말고 `scripts/lib.sh`로 옮겨 두 스크립트가 공유 — 이 이동도 이 태스크에 포함).
- Produces: `scripts/review.sh <id>` — codex 결과를 gemini가, gemini 결과를 codex가 검토해 `tasks/<id>/review.codex-by-gemini.md`, `review.gemini-by-codex.md` 저장. 출처가 `실패:`로 시작하는 결과는 검토를 건너뛰고 건너뜀을 기록. 종료코드 규칙은 conduct.sh와 같다.

- [ ] **Step 1: 실패하는 테스트 작성** — `test_review_pairs`(두 검토 파일 생성), `test_skip_failed_source`(codex.out.md가 `실패:`면 해당 검토 파일 첫 줄 `건너뜀:`), `test_conduct_still_passes`(리팩터링 뒤 Task 2 테스트 전부 통과).
- [ ] **Step 2: 실행해 실패 확인** — FAIL.
- [ ] **Step 3: 구현** — `invoke_agent`를 `scripts/lib.sh`로 옮기고 두 스크립트가 `source`. 검토 프롬프트: "다음 결과를 AGENTS.md 규칙에 비추어 오류·근거 부족·경전과 다른 점을 지적하라." `AGENTS.md`에는 종합 절차(세 결과와 검토문을 읽고 `report.md`에 합의점·이견·미확인 항목으로 정리)를 추가.
- [ ] **Step 4: 통과 확인** — `bash tests/run.sh` → 전부 PASS.
- [ ] **Step 5: 커밋** — `git add scripts tests AGENTS.md && git commit -m "교차 검토 스크립트 추가"`

## Self-Review

- 스펙 커버: 장부 구조(Task 1~2), 호출·실패 격리(Task 2), 교차 검토·종합(Task 3), 공통 규칙·안전(Task 1~2). Antigravity 연동은 스펙대로 후속 과제.
- 이름 일관: `invoke_agent`, `TASKS_DIR`, `CONDUCT_TIMEOUT`, `<agent>.out.md`가 전 태스크에서 동일.
- 열린 위험: CLI 플래그는 설치 버전에 따라 다를 수 있어 `invoke_agent` 한 곳에 격리했다.
