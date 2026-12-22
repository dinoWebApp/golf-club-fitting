# 02_prd_update.md — AI 도메인·FIT/UI 문서 현행화 (구현 전)

작성: 2026-12-22 / 검증 주체: 오케스트레이터 / 모드: 절약(lite)

## PRD 명세 정합성 검증 결과

| 절 | 범위 | 검증 |
|---|---|---|
| §4.2 피팅 엔드포인트·처리 흐름 | L88-109 | ✓ 완비 — 5엔드포인트, 동기 실행 + pending→completed/failed 전이, 로딩 상태 요구 |
| §5 UI 명세 | L110-124 | ✓ 완비 — 입력 폼(2섹션·힌트·셀렉트·로딩 오버레이), 결과 상세(배지·6클럽·스펙표·근거), 목록(배지·삭제 확인) |
| §6 ZAI API | L125-164 | ✓ 완비 — 엔드포인트(기본값·credentials 오버라이드), 모델/thinking 고정, Bearer, 60s, JSON 스키마 |
| §7.4 AI-001~006 | L192-200 | ✓ 완비 — 모델 고정, 키 credentials, 1회 재시도, 예외 미노출, 6종 완결, ai_model |
| §7.5 UI-001~003 | L201-208 | ✓ 완비 — uibowl 참조, Turbo/Stimulus, 모바일 우선 |
| §8 ERR-AI-001~004 | L209-221 | ✓ 완비 — 문구 확정 |
| §9 ZAI 상수 | L233-241 | ✓ 완비 — MODEL/THINKING_LEVEL/DEFAULT_BASE_URL/TIMEOUT |

## 결정

- **PRD 수정 불필요** — AI·FIT/UI 명세가 구현 수준으로 완비.
- 이전 작업에서 반영된 §3.1 `club_model_name` 문구가 AI 응답 `model_name`과의 매핑을 이미 명시(L64) — 추가 변경 없음.
- 구현 수준 결정 (PRD 반영 없이 구현에서 기록):
  1. HTTP 클라이언트는 **표준 라이브러리 Net::HTTP** 사용 — 신규 gem 추가 없음 (PRD가 특정 gem 미지정)
  2. AI 응답 파싱 시 코드펜스(```json 등) 제거 등 방어 파싱 — §6 "JSON 객체 강제 프롬프트 + 파싱"의 구현 세부
  3. thinking 파라미터 형식은 §6 L136 안내("구현 시점 공식 문서의 thinking/reasoning 파라미터")에 따라 구현 — 실호출 검증은 사용자 credentials 설정 후 별도 확인
- AGENTS.md 로드맵 3개 항목 체크는 Phase 9에서.
