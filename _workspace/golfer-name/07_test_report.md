# Phase 7 테스트 보고 — golfer_name(INPUT-009) 테스트 갱신

## 결과: **68 runs, 417 assertions, 0 failures, 0 errors — GREEN / rubocop 0 offenses**

(기존 60건 → 68건: INPUT-009 모델 4건 + 통합 3건 + 프라이버시 1건 신규)

## 갱신 목록 (소스 수정 없음 — 테스트만)

| 파일 | 변경 |
|---|---|
| `test/integration/fitting_flow_test.rb` | valid_params에 `golfer_name: "테스트유저"` 추가 → 10 failures 해소. 신규 case18(show 첫 배지 이름 표시)·case19(목록 행 제목)·case20(누락 POST → 422 + 필드 에러) |
| `test/models/fitting_session_test.rb` | valid_attributes에 `golfer_name: "홍길동"` 추가 → fixture 없음, errors 원인 해소. INPUT-009 4건 신규: nil/공백 전용 거부, 20자/21자 경계, strip 저장(normalizes), 공백 포함 raw 22자→strip 20자 통과 |
| `test/models/club_fitting_test.rb` | setup 및 "same position" 테스트의 `FittingSession.create!`에 golfer_name 추가 → 10 errors 해소 |
| `test/services/fitting/generate_service_test.rb` | valid_attributes에 `golfer_name: "김철수"` 추가. 신규 case11b: system+user 프롬프트에 "김철수" 부재 단언(프라이버시, private 메서드 send 호출) |

## 발견 이슈 분류

- **테스트 오류(수정 완료)**: golfer_name 누락으로 인한 RecordInvalid 10건 + presence 실패 23건 — 전부 테스트 갱신으로 해소.
- **메시지 관찰(소스 아님)**: `errors[:golfer_name]`는 i18n 본문 "필수 입력입니다"만 반환(attribute 접두사는 full_message 조합 시에만 부착). 케이스 20·모델 케이스는 실제 렌더 본문 기준 "필수 입력입니다"로 단언함. 기존 case15의 "Rails 기본 영문 메시지 관찰 대상" 코멘트와 동일 계열.
- **코드 버그: 없음.** 소스(app/, config/)는 1줄도 수정하지 않음.

## 검증

- `bin/rails test` → 68 runs, 0 failures, 0 errors
- `bundle exec rubocop` → 45 files inspected, no offenses
