# 03 구현 — 샤프트 정량 스펙(CPM·샤프트 무게·킥 포인트·토크) 프롬프트 추가

## Diff 요약

### app/services/fitting/generate_service.rb — `system_message`만 수정
- specs 안내 목록에 `샤프트 무게(g)/토크(°)/킥 포인트(중·중고·선단 등)/CPM(주파수)` 추가
- 신규 2문장: 샤프트 정량 스펙 4종은 애프터마켓 피팅샤프트 공개 스펙 기준으로 제시, CPM은 측정 조건에 따른 추정치임을 필요 시 표기(실측처럼 서술 금지)
- 기존 규칙(스윙 웨이트·세트 개별 키·영문 원문·애프터마켓 한정·JSON-only·완결성 완화) 전부 유지

### test/services/fitting/generate_service_test.rb — 신규 회귀 1건
- `case11i`: system_message에 "CPM"/"샤프트 무게"/"킥 포인트"/"토크" 4종 포함 단언(기존 case11b~g와 동일 send 접근)

## 미변경
user_message / request_fitting / extract_and_validate_clubs / lib/zai/client.rb / 모델 / 뷰 (브리핑 금지 준수)

## 검증 결과
- `bundle exec rubocop`: 48 files inspected, no offenses
- `bin/rails test`: 84 runs, 506 assertions, 0 failures, 0 errors, 0 skips (기존 83건 + 신규 1건, 전부 green)
- AI 실호출 없음 (stub 테스트만)

## Phase 6 반영
리뷰 WARNING 1건 반영 — 샤프트 정량 스펙 안내에 "공개 스펙을 확인할 수 없는 항목은 추측으로 채우지 말고 생략" 문구 추가. rubocop no offenses, `bin/rails test` 84 runs / 506 assertions / 0 failures (case11i 포함, 테스트 파일 무접촉).

## Phase 6 반영(킥 포인트 괄호 제거)
후속 리뷰 관찰 1 흡수 — L146 specs 나열의 `킥 포인트(High Tip/Mid Tip/Low Tip 등 — 영문 원문)` 괄호 제거 → `킥 포인트는 High Tip/Mid Tip/Low Tip 등 영문 원문`(가짜 키 복사 근본 차단). rubocop no offenses, `bin/rails test` 96 runs / 587 assertions / 0 failures.
