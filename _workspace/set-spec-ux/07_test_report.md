# Phase 7 테스트 보고 — 세트 클럽별 스펙 UX + 토크·CPM 클럽별 제시 (절약 모드)

날짜: 2026-12-26 · 실행: `bin/rails test` + `bundle exec rubocop`

## 결과 요약
- **93 runs, 572 assertions, 0 failures, 0 errors, 0 skips** — 기존 84건 전부 유지(삭제 없음), 신규 9건 추가
- Rubocop: 49 files inspected, no offenses

## 신규/갱신 파일
| 파일 | 구분 | 내용 |
|---|---|---|
| `test/helpers/fittings_helper_test.rb` | 신규 | grouped_specs 5건 — 혼합 세트형 분류·순서 보존·라벨 접미 제거, 접미 없는 키(common+clubs 비움), 중첩·빈 괄호 fail-safe, 빈 해시, nil |
| `test/integration/fitting_flow_test.rb` | 갱신 | case23(세트형 탭 UI: tablist/탭 5I·6I·50°/panel/세트 공통), case24(첫 탭 aria-selected=true·나머지 false), case25(단일 클럽 레거시 → 탭 마크업 없이 단일 표) |
| `test/services/fitting/generate_service_test.rb` | 갱신 | case11j — system_message에 "클럽별 개별 스펙 키", "토크(5I)"·"CPM(5I)"·"킥 포인트(5I)", "CPM은 각 클럽…반드시 제시한다" 단언 |

## 발견 이슈 분류
1. **코드 버그 (저심각, 블로킹 아님)**: `FittingsHelper#grouped_specs`는 nil에 가드가 없어 `NoMethodError`(`specs.each`). 뷰 `_club_fitting.html.erb`가 `club_fitting.specs || {}`로 방어하므로 프로덕션 유입 경로는 없음. 헬퍼 단독 호출 시엔 위험 — nil 가드 추가 권장. 소스 수정 금지 제약에 따라 해당 동작을 회귀 문서 테스트로 고정(`assert_raises(NoMethodError)` + 주석).
2. **브리핑 문구 vs 소스 불일치**: CPM 필수 문구가 소스에는 "필수"가 아니라 "반드시 제시한다"로 서술됨(generate_service.rb L149). 테스트는 실제 문구를 단언.
3. **테스트 자체 오류 2건** (스스로 수정, 재실행 green): (a) 클럽 그룹 첫 등장 순서 기대값 오류(실제 `["5I","6I","50°"]`가 올바른 삽입 순서), (b) 탭 버튼 라벨 앞 개행으로 `>5I</button>` 부분문자열 매치 실패 → regex로 교정.

## 판정
- 코드 버그 vs 테스트 오류 구분 완료 — 위 1건만 코드 측, 나머지는 테스트 보정
- ZAI 실호출 없음(스텁만), credentials 접촉 없음
