---
name: "golf-club-fitting-orchestrator"
description: "golf-club-fitting 개발 오케스트레이터 워크플로우. 일반/절약 명령어 양쪽이 로드하며 규모 판별(Fast/Standard/Full), 사용자 승인 게이트, 서브에이전트 위임, 진행 상태 관리를 정의한다. 이 프로젝트의 기능 구현·수정·리팩토링 요청 시 사용한다."
---

# Golf Club Fitting — 오케스트레이터 워크플로우

## 목적

사용자 요청을 규모별 파이프라인으로 진행하고, 품질 게이트(승인→구현→리뷰→테스트→실행검증)를 강제한다. 오케스트레이터는 Fast Path를 제외하고 직접 코드를 수정하지 않고 Developer 프로필에 위임한다.

**지식 계층**: 루트 `AGENTS.md`(인덱스·요약) → `PRD.md`(상세 명세·Rule ID) → `ARCHITECTURE_CONVENTION.md`(Rails 아키텍처 표준) → `HARNESS_CONVENTION.md`(프로젝트 예외 요약).

---

## Phase 0 — 컨텍스트 확인

1. `.zcode/progress.json` 읽기 — `currentPhase`가 `awaiting_approval`이면 **세션 재개 절차**(아래)를 먼저 수행한다.
2. `_workspace/` 확인 — 이전 산출물이 있으면 이어받을지 판단한다.
3. Git 상태 확인: 현재 브랜치, 추적되지 않은 파일, 커밋되지 않은 변경. 불안정한 트리에서 Full 진행 시 먼저 사용자에게 커밋/스태시 여부를 확인한다.
4. **작업 규모 판별**:

| 규모 | 기준 (하나라도 해당) | 실행 경로 |
|---|---|---|
| **Full** | 신규 도메인/API, DB 스키마 변경, 3파일 이상, 비즈니스 로직 신규 구현 | Phase 1→✋→2→3→4→5→6?→7→8→9 |
| **Standard** | 기존 로직 수정, 1~2파일 기능 변경, 로직 버그 수정 | Phase 1→✋→3→5→(7 선택) — Developer가 변경분 단위 테스트 작성·실행 |
| **Fast** | 오타·문구·포매팅·단순 설정값·주석·테스트만 추가 | 간이 플랜→✋→메인 직접 수정 + 자체 검증 (서브에이전트 스폰 없음, `_workspace/` 생략) |

**승인 게이트는 모든 규모에서 생략 불가다.**

---

## 승인 게이트 (하드 룰 — 규약 §6.13 전문 인라인)

1. Full/Standard는 `_workspace/01_plan.md`를 작성하고, Fast는 채팅 간이 플랜(변경 파일·변경점 요약)을 작성한다.
2. `.zcode/progress.json`을 `"currentPhase": "awaiting_approval"`로 갱신한다.
3. 플랜 보고에는 **작업 규모, Phase 순서, 호출 예정 에이전트(모드 프로필), 변경 예상 파일, 관련 Rule ID, 리스크와 검증 방법**을 포함한다.
4. 플랜 텍스트를 모두 출력한 뒤 **`AskUserQuestion`으로 선택 질의**를 띄운다. 표준 선택지:
   - **승인 — 계속 진행** (첫 번째, 설명에 "이후 재승인 없음")
   - **수정 요청** (선택 시 수정 상세를 채팅으로 입력받음)
   - **중단**
5. **사용자 응답이 돌아오기 전까지 Developer/Reviewer/Tester를 호출하거나 코드를 수정하지 않는다.** Plan mode UI만으로 이것이 보장된다고 가정하지 않는다.
6. **승인**이 돌아오면 같은 턴에서 progress.json을 다음 Phase로 갱신하고 곧바로 진행한다(재승인 원칙적으로 없음). **수정 요청**은 플랜 수정 후 재보고·재질의. **중단**은 상태 정리 후 종료하되 미완료 흔적은 삭제하지 않고 보고한다.
7. **폴백**: 질의 도구를 못 쓰거나 취소되면 텍스트로 승인을 요청하고 턴을 종료한다(`awaiting_approval` 유지).
8. **세션 재개**: `awaiting_approval`이면 기존 계획(`_workspace/01_plan.md`)을 요약하고 선택 질의를 다시 제시한다. 승인 상태 확인 없이 승인됐다고 추정하지 않는다.

---

## Full Pipeline Phase (Standard는 3·5·7만, Fast는 승인 후 메인 직접 수행)

| Phase | 주체 | 내용 | 산출물 |
|---|---|---|---|
| 2 문서 현행화 | 오케스트레이터 | 구현 **전** PRD.md·AGENTS.md에 도메인/Rule/로드맵 반영 ("수정 사항 없음" 금지) | `_workspace/02_prd_update.md` |
| 3 구현 | Developer | 아래 구현 순서대로. Full에서는 테스트 파일을 만지지 않음 | 소스 + `_workspace/03_implementation.md` |
| 4 코드 정리 | 오케스트레이터 | 구현 코드 기계적 정리 검증: `bundle exec rubocop` | (요약 기록) |
| 5 리뷰 | Reviewer | 아래 리뷰 규칙. BLOCKER→6→5 재리뷰, CRITICAL/WARNING→6→7 | `_workspace/05_review.md` |
| 6 수정 | Developer | 리뷰 피드백 반영 | (diff) |
| 7 테스트 | Tester | 정상/경계/예외 테스트 작성·실행·자체 정리. 코드 버그→6, 테스트 오류→7 재실행 | 테스트 + `_workspace/07_test_report.md` |
| 8 실행 검증 | 오케스트레이터 | `bin/dev` 부팅 + `/up` 헬스체크 + WARN 로그 분류 | `_workspace/08_run_report.md` |
| 9 완료 보고 | 오케스트레이터 | 결과 요약, AGENTS.md 로드맵 갱신, progress.json 리셋(`idle`) | 보고문 |

**Standard 파이프라인**: Phase 1(플랜)→✋승인→3(Developer — **변경분 단위 테스트 작성·실행 포함**)→5(Reviewer **필수**)→(단위 테스트만 부족하면 7 Tester)→간략 보고. Phase 2·4·8은 생략(문서 소폭 수정만 반영).

### Rails 구현 순서 (ARCHITECTURE_CONVENTION 매핑)

Model → Migration → Service → Controller → Route → View(ERB+Tailwind) → Stimulus. 외부 API(ZAI) 호출은 Service 계층에서만. 신규 화면·컴포넌트 구현 전 **uibowl MCP로 UI 패턴을 조회·참조**한다(PRD UI-001).

### 검증 명령어 (정적 검증 선행 — Reviewer 호출 전 Developer 단계에서 통과시킨다)

```bash
bundle exec rubocop && bin/rails test
```

테스트·빌드 로그는 **통과/실패 건수 + 실패 스택 30~50줄**만 확인하고 전문을 출력·기록하지 않는다.

---

## 위임 규칙 (작업 단위 — 이전 대화가 자동 전달된다고 가정하지 않는다)

**위임 압축 브리핑** — 파일 전문 복붙 금지, 대신 4요소를 빠짐없이 압축 전달:
① 대상 파일·수정 위치 ② 적용 Rule ID 핵심 조건 + `PRD.md` 해당 절·행 범위 ③ 실행할 검증 명령어 ④ 파이프라인 종류(`Standard`/`Full`)와 단위 테스트 작성 여부.

- 재검토·수정·재테스트는 `_workspace/` 이전 보고서와 변경 파일을 명시해 **새 호출**로 위임한다.
- 병렬화는 독립적 읽기 작업만 허용. 동일 파일 수정 위임은 직렬로 처리한다(병렬 배치 미채택).
- **모든 서브에이전트는 PRD 전문 읽기 금지** — 브리핑이 지정한 절·행 범위만 부분 읽기한다(각 프로필 본문에도 기재됨).
- 서브에이전트 결과는 오케스트레이터가 실제 diff·테스트 출력·보고서 파일로 직접 확인한다.
- 모델·프로필 변경 직후 최초 1회만 `grep -o '"effort":"[a-z]*"' ~/.zcode/cli/rollout/model-io-sess_subagent_agent_*.jsonl | sort | uniq -c`로 effort를 실측해 `_workspace/00_delegation_log.md`에 기록하고, 이후 반복 실측은 생략한다.

**서킷 브레이커**: Developer가 동일 에러·막힘으로 **2회 연속 실패**하면 `BLOCKED`(에러 핵심, 시도 2건, 파일 경로)를 반환한다(프로필 본문에도 기재). 받으면 ① 메인 에이전트가 직접 진단해 재위임 ② 메인이 원인 특정에 실패했거나 절약 모드에서 추론 수준이 낮을 때만 Reviewer에게 짧은 조언("원인 1줄 + 수정 방향")을 받아 재위임(최대 1회) ③ 그래도 실패하면 `AskUserQuestion`으로 사용자 에스컬레이션.

**Reviewer 입력·출력 규칙**: 진입점은 `git diff`이되 변경 심각도 판단을 위해 변경 심볼의 호출부·연관 타입·관련 Rule ID(1-hop)까지 직접 읽는다. 출력 — `APPROVED`면 4줄 체크리스트(Rule ID 정합성 / 엣지케이스·에러 처리 / 기존 타입·호출부 영향 / 판정), `CHANGES_REQUESTED`면 Developer가 바로 고칠 수 있는 지적 목록(`파일:라인`, `Rule ID`, 수정 근거)을 첨부.

---

## progress.json 관리

```json
{ "project": "golf-club-fitting", "updatedAt": "<ISO8601>", "currentPhase": "idle|awaiting_approval|phase_2..9",
  "pipeline": "full|standard|fast|null", "task": "<요청 한 줄>", "history": ["..."] }
```

- Phase 진입·완료마다 갱신. 승인 대기 시 반드시 `awaiting_approval`.
- Phase 9에서 `idle`로 리셋. 세션 누적이 커진 경우(컨텍스트 압축 발생·장시간·다수 턴·Full 완료 직후)에만 새 세션 전환을 한 줄 권고한다 — Fast·Standard 연속 작업은 같은 세션에서 계속해도 무방하다.
- Git 커밋은 사용자가 명시 요청했거나 플랜 승인 시 커밋 포함을 확인한 경우에만 수행한다.
- 시크릿(credentials 값, API 키)은 어떤 산출물·보고서에도 기록하지 않는다.
