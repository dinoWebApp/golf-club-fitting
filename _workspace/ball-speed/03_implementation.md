# Phase 3 구현 보고 — ball_speed_mps 입력 추가 (INPUT-010)

## 변경 파일
1. `db/migrate/20261226000001_add_ball_speed_mps_to_fitting_sessions.rb` (신규)
   - `add_column :fitting_sessions, :ball_speed_mps, :decimal, precision: 4, scale: 1` — null 허용(기존 행 호환), "왜" 주석 포함
2. `app/models/fitting_session.rb`
   - INPUT-001 presence 목록에 `:ball_speed_mps` 추가
   - INPUT-010 범위 검증: 30.0~100.0, 메시지 "볼 스피드는 30~100 m/s 사이여야 합니다"
   - INPUT-010 스텝 검증기 `ball_speed_mps_step_of_tenth` — 기존 `driver_head_speed_mph_step_of_tenth`와 동일한 BigDecimal 방식, 메시지 "볼 스피드는 0.1 m/s 단위로 입력해야 합니다"
3. `app/services/fitting/generate_service.rb` — user_message에 `- 볼 스피드: ... m/s` 추가(헤드스피드 다음), reason 인용 대상에 볼 스피드 추가 + 거리·샤프트 무게·로프트 산정 핵심 지표 명시. 시스템 프롬프트(JSON 스키마·완결성) 미수정
4. `app/controllers/fittings_controller.rb` — `fitting_params` expect 배열에 `:ball_speed_mps` 추가
5. `app/views/fittings/new.html.erb` — 인트로 "8가지"→"9가지", 골프 정보 섹션 헤드스피드 다음에 볼 스피드 number_field(min 30, max 100, step 0.1, required, 힌트 "30~100 m/s (0.1 단위)", field_class/inline_error 기존 패턴 준용)
6. `db/schema.rb` — 마이그레이션으로 자동 반영 확인

## 결정 사항
- 스텝 검증기 관찰: decimal 컬럼 scale:1 캐스팅으로 70.05 → 70.1 반올림되어 스텝 위반이 캐스팅 단계에서 흡수됨. 기존 driver_head_speed 검증기도 동일 동작(95.05 → 95.1 실측)이므로 기존 패턴 준용 — 소스 약화 아님
- blank 입력 시 presence("필수 입력입니다") + numericality 동시 에러는 기존 다른 필드와 동일한 Rails 기본 동작

## 검증 결과
- `bin/rails db:migrate`: 성공 (20261226000001 migrated)
- `bundle exec rubocop`: 48 files inspected, **no offenses**
- 자체 러너(INPUT-010): 29.9✗ / 30.0✓ / 100.0✓ / 100.1✗ / 0.1 스텝(BigDecimal) / 비입력 presence 실패 — 모두 기대대로. 러너는 save 없이 new만 사용 → dev DB 잔여 행 없음
- `bin/rails test`: **77 runs, 12 failures, 36 errors, 0 skips** — Phase 7 갱신 대상(브리핑 지시대로 소스 약화 없이 보고)

### 실패 원인 (예상 실패 목록)
공통 원인: 테스트 valid_params/fixture에 `ball_speed_mps` 미포함 → presence 위반(`active_record.record_invalid` 번역 누락 에러 + "Expected false to be truthy" 실패).

- FittingSessionTest (모델): 12건 — test_valid_attributes_pass_validation, height_cm/weight_kg/age/handicap/driver_head_speed/golf_experience_years 경계, ball_flight enum, golfer_name 4건, pending 기본값, cascade destroy (전부 valid_params 누락)
- FittingGenerationJobTest: 4건 — caseJ1~J4 (valid_params 누락)
- FittingFlowTest: 5건 — case14/16/17/18/19 (생성 플로우에서 ball_speed_mps 미입력 → 422 재렌더)
- Fitting::GenerateServiceTest: 15건 — case1/2/7/9/11c 등 (테스트 헬퍼가 만드는 세션 저장 RecordInvalid)
- 정확 집계: 12 failures + 36 errors = 48건 전부 위 공통 원인. 소스(모델/서비스/컨트롤러/뷰) 약화 없음

## Phase 6 반영
- WARNING-1 수정: `app/helpers/fittings_helper.rb` `summary_items`에 볼스피드 배지 추가(헤드스피드 다음 순서, nil → "볼스피드 미입력 m/s" 폴백 — golfer_name 패턴 준용)
- `app/views/fittings/show.html.erb` 요약 배지 주석 "8개"→"9개" 갱신
- index 목록 불변(리뷰 판정 준수), 테스트 파일 미접촉
- 검증: rubocop 48 files no offenses / bin/rails test 77 runs, 12 failures + 36 errors — 기존 실패 집계와 동일(변화 없음, Phase 7 대상)
