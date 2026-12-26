# 05_review.md — 스펙 키 단위 괄호 오인 버그 수정 (Phase 5, 절약 모드)

판정일: 2026-12-26 / Reviewer(lite) / 대상: git diff HEAD

## 판정: APPROVED

| # | 항목 | 결과 |
|---|---|---|
| ① | Rule ID 정합 | FIT-002 2026-12-26 보강(스펙 키 단위 괄호 금지, 단위는 값에 — 예: `샤프트 무게: 68g`)이 PRD §7.3 L191과 system_message L147 신규 규칙 문구로 일치. "단, 클럽 식별자 접미는 금지가 아니다" 단서로 세트 개별 키 규칙(L149-150, `길이(5I)`·`스윙 웨이트(50°)` 예시 무변경)과 모순 없이 공존. JSON-only·6종 완결·영문 원문 규칙(FIT-002/AI 도메인) 무손상. 안내 문구 `샤프트 무게(g)`·`토크(°)`·`CPM(주파수)` → 단위 괄호 제거 확인(잔여 단위 괄호는 금지 규칙의 부정 예시뿐) |
| ② | 엣지케이스·에러 처리 | `UNIT_IDENTIFIERS` 판정은 캡처 접미 전체에 대한 `exclude?` 정확 일치 — 부분 일치 없음. `50°`(downcase 무변)≠`°`로 클럽 유지, `g`·`°`·`%`는 common 원문 표시(데이터 무손실, FIT-004). downcase는 비교 전용 — `identifier = match[2]` 원본 대소문자 유지(`5I`·`PW` 탭 라벨 보존). `[^()]+`로 match[2] nil 불가. 기존 운영 혼합 데이터(clubs≥2 탭 + 세트 공통 하단 / 클럽 키 없으면 단일 표) 하위 호환. 헬퍼 nil 가드 부재는 기존 KNOWN ISSUE 그대로(뷰 `specs \|\| {}` 방어, 테스트 문서화 유지) |
| ③ | 기존 타입·호출부 영향 | `grouped_specs` 유일 호출부 `_club_fitting.html.erb:2` 무변경 — 반환 구조(`{common:, clubs:}`) 동일이라 뷰·spec_tabs 컨트롤러 영향 없음. 기존 grouped_specs 테스트 5건(혼합 키·접미 없음·중첩/빈 괄호 fail-safe·빈 해시·nil 문서화)과 case11 시리즈 무손상(신규 case11k는 순수 삽입). 테스트 93→96 runs 증분이 신규 3건과 정확히 일치 |
| ④ | 판정 | **APPROVED** — bin/rails test 96 runs / 587 assertions / 0 failures, rubocop 49 files no offenses, AI 실호출 없음(FakeClient 스텁). 범위 준수: helper 방어 + system_message 문구 + 테스트 2파일 + PRD FIT-002 보강 외 무변경(뷰·모델·컨트롤러·잡 0) |

## 관찰 사항 (블로킹 아님)
1. **WARNING(후속 여지)**: system_message 항목 목록의 `킥 포인트(High Tip/Mid Tip/Low Tip 등 — 영문 원문)`는 값 나열 괄호로 단위 괄호 금지 규칙의 범위 밖 — 모델이 `킥 포인트(High Tip)` 형태로 키를 복사하면 헬퍼가 가짜 클럽 탭 "High Tip"을 만든다(단위 목록에 없음). 본 변경 이전부터 존재한 표기이며 운영 실측 버그는 단위 괄호(g·°)에 한정되어 이번 범위 밖. 근본 차단은 "클럽 식별자 접미 외 괄호 금지"로 규칙 확장 + 헬퍼 화이트리스트 반전이 필요 — 후속 작업 권장.
2. 단위 목록 9종 중 테스트는 g·°·% 3종만 단언 — 판정 메커니즘(단일 Array 조회)은 동일하므로 수용 가능. lbs·oz·inch 등은 실측 유입 시 보강 여지.
