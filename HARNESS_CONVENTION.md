# HARNESS_CONVENTION.md — 프로젝트 적용 요약 (1페이지)

**적용 규약**: 전역 `~/.zcode/skills/harness/HARNESS_CONVENTION.md` **v4.2.7** (2026-12-21)
**적용일**: 2026-12-22 · **병렬 배치(§6.14)**: 미채택

세부 절(Phase 상세, 병렬, 예시 등)은 이 파일에 복사하지 않는다 — 전역 원본을 부분 읽기한다. 이 문서는 적용 버전과 **프로젝트 예외·특화 규칙**만 담는다.

---

## 1. 구성 요약

| 리소스 | 경로 |
|---|---|
| 일반 명령어 | `.zcode/commands/golf_club_fitting_orchestrator.md` (메인 GLM-5.4) |
| 절약 명령어 | `.zcode/commands/golf_club_fitting_orchestrator_lite.md` (메인 GLM-5.3-Flash) |
| 공통 워크플로우 | `.zcode/skills/golf-club-fitting-orchestrator/SKILL.md` (양쪽 명령어 공유) |
| 서브에이전트 6개 | `.zcode/agents/golf-club-fitting-{developer,reviewer,tester}{,-lite}.md` |
| 진행 상태 | `.zcode/progress.json` · 산출물 `_workspace/` |

모델(2026-12-22 ListModels 실측 — `account:zai-individual-coding-plan/*`, GLM-5.4 존재 → 폴백 불필요):
developer=Flash/high · reviewer=GLM-5.4/high(읽기전용) · tester=Flash/high · lite 3종=Flash(low/high/low). `model`은 반드시 `providerId/modelId` 슬래시 형식.

## 2. 프로젝트 예외·특화 규칙 (전역 규약에 대한 덮어쓰기)

1. **아키텍처 최상위 기준**: 루트 `ARCHITECTURE_CONVENTION.md` v1.2.1 (Rails 8.1 풀스택 — 계층 의존, ERB+Hotwire, Anti-Patterns). 하네스의 구현 순서·계층 규칙은 이 문서가 우선한다.
2. **Rails 구현 순서**: Model → Migration → Service → Controller → Route → View(ERB) → Stimulus. Phase 4 정리 도구는 `bundle exec rubocop`(+`bin/rails test` 컴파일성 확인), Phase 8 실행 검증은 `bin/dev` 부팅 + `/up` 헬스체크 + 로그 WARN 분류.
3. **프로덕트 런타임 AI 모델 고정**(PRD AI-001): 앱이 호출하는 모델은 `glm-5.3-flash` + thinking low. 이는 **하네스 모델 정책과 무관**이며 코드·프롬프트에서 임의 변경 금지.
4. **시크릿**: API 키·관리자 비밀번호는 Rails credentials(`config/credentials.yml.enc`)에서만. 소스·문서·`_workspace/`·로그에 평문 기록 금지(AUTH-003/AI-002).
5. **UI 작업**: 신규 화면·컴포넌트 구현 전 uibowl MCP로 출시 화면 패턴을 참조한다(PRD UI-001).
6. **참조 스킬 온디맨드**: business-rules/feature-dev/review-checklist/test-patterns 등 독립 스킬은 분리할 만한 분량이 생길 때만 생성 — 현재는 AGENTS.md+PRD로 충분.
7. **Git**: Phase 9의 커밋은 사용자가 명시 요청했거나 플랜 승인 시 커밋 포함을 확인한 경우에만 수행한다.

## 3. 하드 룰 (전역 §5 요약 — 프로젝트 동일 적용)

- 승인 게이트: `AskUserQuestion` 승인 전 서브에이전트 호출·코드 수정 금지 (모든 규모 공통)
- 이중 진입점 + 단일 워크플로우 스킬 / 6개 프로필 / 슬래시 모델 ID
- 문서 선행: API·도메인·규칙 변경은 구현 전 PRD.md·AGENTS.md 반영
- 파일 경로 불변: `.zcode/progress.json`, `_workspace/`
- 모델·프로필 변경 후 최초 1회 effort 실측: `grep -o '"effort":"[a-z]*"' ~/.zcode/cli/rollout/model-io-sess_subagent_agent_*.jsonl | sort | uniq -c` → `_workspace/00_delegation_log.md` 1회 기록 후 생략

## 4. 규모 파이프라인 (전역 §6.1 동일)

| 규모 | 경로 |
|---|---|
| Fast (오타·문구·설정값·포매팅·테스트 추가) | 승인 → 메인 직접 수정 + 자체 검증 |
| Standard (1~2파일 로직 수정·버그픽스) | 승인 → Developer(단위테스트 포함) → Reviewer 필수 → (Tester 선택) |
| Full (신규 도메인·API·스키마·3파일+) | Phase 0→1→✋승인→2→3→4→5→6?→7→8→9 |
