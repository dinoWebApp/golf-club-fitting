# Phase 7 테스트 보고 — ball_speed_mps (INPUT-010)

- 최종: **83 runs, 498 assertions, 0 failures, 0 errors** (기존 12 failures + 36 errors → 전부 해소)
- `bundle exec rubocop`: 48 files, no offenses

## 갱신 (기존 케이스 해소)
- `test/models/fitting_session_test.rb` — valid_attributes에 `ball_speed_mps: "70.0"`, nil 필수 리스트에 필드 추가
- `test/services/fitting/generate_service_test.rb` — valid_attributes에 `ball_speed_mps: 72.5`
- `test/jobs/fitting_generation_job_test.rb` — valid_attributes에 추가
- `test/integration/fitting_flow_test.rb` — valid_params에 `"72.5"` 추가
- `test/models/club_fitting_test.rb` — setup 및 "same position allowed in different session"의 세션 생성 2곳에 추가 (2차 실행에서 발견된 누락 지점, fixtures 미사용)

## 신규 케이스 (INPUT-010)
- 모델: nil/blank 거부("필수 입력입니다"), 29.9✗/30.0✓/100.0✓/100.1✗/"abc"✗, 70.05→BigDecimal("70.1") 캐스트 흡수 통과
- 서비스: case11h — user_message에 "볼 스피드"/"72.5" 포함 (private send)
- 통합: case21 — show 요약에 "볼스피드 72.5 m/s" 배지 표시(Phase 6 WARNING 회귀), case22 — 누락 POST → 422 + "필수 입력입니다"

## 발견 이슈 분류
- 코드 버그: 없음 — 소스(app/) 수정 없음
- 테스트 오류: club_fitting_test의 2번째 FittingSession.create! 누락만 추가 보정 (1회)
- AI 실호출·credentials 접촉 없음 (FakeClient 스텁만 사용)
