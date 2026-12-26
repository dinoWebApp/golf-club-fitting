# 05_review.md — 세트 클럽별 스펙 탭 UX + 토크·CPM 클럽별 제시 (Phase 5, 절약 모드)

판정일: 2026-12-26 / Reviewer(lite) / 대상: git diff HEAD

## 판정: APPROVED

| # | 항목 | 결과 |
|---|---|---|
| ① | Rule ID 정합 | FIT-002 2026-12-26 보강(토크·CPM·킥 포인트 클럽별 개별 키, CPM 클럽별 필수+추정치 표기)이 system_message L148-151 확장과 일치. PRD §5 탭 UI(UI-002) 명시와 `_club_fitting.html.erb` 분기(clubs ≥2 탭 + 세트 공통 고정, ≤1 단일 표) 일치. 구현 전 PRD 선반영 준수. CPM 검증 미강제는 FIT-005와 동일한 "프롬프트 수준 유도" 정책상 올바름 |
| ② | 엣지케이스·에러 처리 | `grouped_specs` 정규식 러너 검증: 운영 혼합 키(`길이(5I)`·`스윙 웨이트(50°)`) 정상 분류·순서 보존·라벨 접미 제거, 값의 괄호(CPM "258(측정...)") 무영향. 중첩 괄호·빈 괄호 키는 common fail-safe → 데이터 숨김 없음(FIT-004 무결성). nil specs → `specs \|\| {}` 로 기존과 동일 미출력 |
| ③ | 기존 타입·호출부 영향 | `show.html.erb` 렌더 경로 무변경. clubs ≤1 분기는 `_spec_table` 추출 전과 동일 마크업(하위 호환). aria-selected `<%= i.zero? %>`는 `false.to_s`="false"로 정상 렌더. tab/panel ID에 `club_fitting.id` 접미 → 카드 간 충돌 없음. 컨트롤러 클래스 토글 4종이 마크업·빌드 CSS와 일치(동적 클래스 생성 없음) |
| ④ | 판정 | **APPROVED** — 테스트 84 runs / 506 assertions / 0 failures, rubocop 48 files no offenses, tailwindcss:build 산출물(탭 4클래스 포함) 확인, AI 실호출 없음. test/·spec/ 무변경(Phase 7 미수정 확인) |

## 관찰 사항 (블로킹 아님, WARNING 미만)
1. 탭 키보드 접근성: 버튼 네이티브 Enter/Space는 동작하나 WAI-ARIA 권장 화살표 키 로빙(tabindex 순환)은 미구현 — 1인 관리자 앱 규모에서 수용 가능. 후속 여지.
2. system_message 예시 문장 2줄 연속(확장 예 + 구예) — 내용 모순 없는 중복. 프롬프트 토큰 소량 증가만 있음.
3. `data-spec-tabs-target="tablist"` 는 컨트롤러 `static targets` 미선언 — Stimulus가 조용히 무시(에러 없음), 미사용 속성.
