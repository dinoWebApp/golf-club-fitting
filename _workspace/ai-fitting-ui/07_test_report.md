# Phase 7 테스트 보고서 — AI 도메인 + FIT/UI (절약 Tester, 2026-12-22)

## 실행 결과

- 전체 스위트: **60 runs, 351 assertions, 0 failures, 4 errors, 0 skips** (연속 2회 동일 결과 — 결정적)
- 신규 테스트: `test/services/fitting/generate_service_test.rb` (10건), `test/integration/fitting_flow_test.rb` (7건) = 17건
- 소요: 약 0.95s (suite 전체), lint: `bundle exec rubocop` 44 files, **no offenses**

## 케이스 매핑 (17건)

| # | 케이스 | 결과 |
|---|---|---|
| 1 | 정상 6종(순서 셔플) → completed, position 고정 순서, model_name→club_model_name 매핑, ai_model 기록 | PASS |
| 2 | 무효 응답 2회 연속 → 정확히 2회 호출, failed, ERR-AI-002 문구 | PASS |
| 3 | 1회 실패·재시도 성공 → completed | PASS |
| 4 | 5종 미완성 → 재시도 후 failed | PASS |
| 5 | specs 문자열 → 재시도 후 failed (Phase 6 CRITICAL 2 회귀) | PASS |
| 6 | specs 빈 해시 {} → failed (RecordInvalid→parse_failed 경로) | PASS |
| 7 | 코드펜스 JSON → 정상 파싱 completed | PASS |
| 8 | ConnectionError → 1회 호출, 재시도 없음, ERR-AI-003 문구 | PASS |
| 9 | ApiError(500) → ERR-AI-004 문구 | PASS |
| 10 | 키 미설정 → 0회 호출, ERR-AI-001 문구, ai_model nil | PASS |
| 11 | 미인증 5액션 전부 302 /login (AUTH-001) | PASS |
| 12 | GET /up → 200 | PASS |
| 13 | 유효 입력+서비스 성공 → show 리다이렉트+notice | **ERROR — 코드 버그 B2** |
| 14 | 서비스 실패 → show + error_message 표시 | **ERROR — 코드 버그 B2** |
| 15 | 무효 입력 → 422 + 필드 에러 | **ERROR — 코드 버그 B1** (메시지 언어 관찰은 아래) |
| 16 | 목록 최신순·배지 라벨·DELETE→root+파기 | PASS |
| 17 | show completed position 순 렌더 + form 내부 로딩 오버레이 | **ERROR — 코드 버그 B1** (GET new 단계) |

## 발견 이슈

### 코드 버그 (소스 수정 금지 원칙 — Developer 수정 필요, 동일 에러 2회 이상 재현)

- **B1 [CRITICAL] `app/views/fittings/new.html.erb:24`**: `form_with model: @fitting_session`이 존재하지 않는 `fitting_sessions_path`를 추론 → **GET /fittings/new 자체와 422 재렌더가 모두 500**. 수정 방향: `form_with model: @fitting_session, url: fittings_path` (또는 `scope` 지정). 3회 재현(동일 스택).
- **B2 [CRITICAL] `app/controllers/fittings_controller.rb:26,29`**: `redirect_to @fitting_session`이 `fitting_session_url`을 추론하나 라우트는 singular `resources :fittings`(= `fitting_url`)뿐 → **create 성공/실패 양쪽 분기 모두 500**. 수정 방향: `redirect_to fitting_url(@fitting_session)`. 3회 재현(동일 스택).
- 두 버그 모두 실사용 화면(피팅 폼 진입·생성)을 전면 차단하는 수준. B1/B2 수정 후 케이스 13~15·17은 즉시 재검증 가능하도록 테스트는 정상 동작을 단언하는 상태로 유지했다.

### 테스트 이슈 (스스로 해소)

- Rails 8 기본 조합에는 mocha `Object#stub`이 없어 클래스 싱글턴 직접 교체 헬퍼를 작성. 초기 버전이 ensure 없이 복원해, 병렬 워커 프로세스에서 스텁이 누출되어(케이스 13/14 실패 경유) 후속 서비스 테스트가 간헐 오염 → `ensure` 복원으로 해소. 이후 전체 스위트 2회 연속 동일 결과.
- **트랜잭션 롤백 관찰**: 케이스 6(빈 specs → RecordInvalid)에서 서비스의 `transaction` 롤백은 프로덕션(외부 트랜잭션 없음)에서 정상(count=0을 `rails runner`로 검증). 단, 테스트 픽스처의 조인 트랜잭션 환경에서는 `requires_new` 없는 내부 트랜잭션이 savepoint를 만들지 않아 롤백 전 행이 테스트 안에서 조회됨 → 케이스 6에서는 행 수 단언을 생략하고 주석으로 기록(테스트 환경 한계, 코드 버그 아님).

### 컨벤션 관찰 (케이스 15 판단 자료 — 모델 레벨 full_messages 실측)

- **범위 위반**: `errors[:height_cm].first`는 "키는 130~220cm 사이의 정수여야 합니다" — 뷰의 인라인 에러는 프리픽스 없이 한국어만 표시(컨벤션 충족).
- **presence 누락**: 커스텀 메시지 없음 → 기본 영문 "can't be blank"("Weight kg can't be blank"). 뷰 인라인 에러에도 영문 노출 → **"한국어 UI 문구" 컨벤션 위반**(Phase 6에서 ko.yml activerecord 영문 유지한 결과의 직접 근거). ko.yml에 activerecord.attributes/people 대응 한국어 라벨+에러 추가 권장.

## 손댄 파일

- 추가: `test/services/fitting/generate_service_test.rb`, `test/integration/fitting_flow_test.rb`
- 수정 없음: app/, lib/, config/, db/ 전체 (기존 43건 회귀 없음 — 60건 중 나머지 46건 green)

## 재실행 (Phase 7 재검) — 2026-12-22

**최종 판정: PASS** — `bin/rails test` **60 runs, 379 assertions, 0 failures, 0 errors, 0 skips**. `bundle exec rubocop` 44 files, no offenses.

### 소스 수정분 확인 (읽기만, 테스트 파일 수정 없음)

- **B1 해소**: `app/views/fittings/new.html.erb:24` — `form_with model: @fitting_session, url: fittings_path` 확인. GET /fittings/new 및 422 재렌더 정상화.
- **B2 해소**: `app/controllers/fittings_controller.rb:26,29` — `redirect_to fitting_url(@fitting_session)` 2곳 확인. create 성공/실패 분기 모두 정상화.
- **한국어 blank**: `config/locales/ko.yml` — `activerecord.errors.models.fitting_session.blank: "필수 입력입니다"` 스코프 확인.

### 케이스 전환 확인 (이전 ERROR → PASS)

| # | 케이스 | 이전 | 재검 |
|---|---|---|---|
| 13 | 유효 입력+서비스 성공 → show 리다이렉트+notice | ERROR(B2) | **PASS** |
| 14 | 서비스 실패 → show + error_message 표시 | ERROR(B2) | **PASS** |
| 15 | 무효 입력 → 422 + 필드 에러 | ERROR(B1) | **PASS** |
| 17 | show position 순 렌더 + form 로딩 오버레이 | ERROR(B1) | **PASS** |

기존 PASS 13건 포함 전체 회귀 없음.

### 컨벤션 관찰 (케이스 15) 최종 상태

- **해소**: blank 누락 케이스는 이제 ko.yml의 `fitting_session` 스코프 덕에 한국어 "필수 입력입니다"로 표시 — 이전 보고의 영문 노출 문제 해소 확인. 뷰 인라인 에러는 계속 프리픽스 없는 한국어(컨벤션 충족).
- **잔여 권고(경미)**: ko.yml 전역 `blank`/`invalid`/`taken`은 영문 유지 — fitting_session 스코프가 커버하는 범위 밖 속성·모델이 생기면 영문 노출 가능. 현 시점 동작에는 영향 없음(관찰만).

### 손댄 파일

- 없음 — 소스 읽기 + 테스트/린트 실행만 수행. 테스트 파일 수정 0건.
