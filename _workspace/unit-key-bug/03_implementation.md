# 03 Implementation — 스펙 키 단위 괄호 오인 버그 수정 (Standard, 2026-12-26)

## Diff 요약

1. `app/helpers/fittings_helper.rb`
   - 상수 추가: `UNIT_IDENTIFIERS = %w[g kg mg ° in inch % lbs oz].freeze` (근거 주석 포함 — 단위 괄호는 클럽 식별자가 아니므로 fail-safe common 원문 표시, 데이터 무손실)
   - `grouped_specs`: 파싱된 식별자가 단위 상수와 **정확 일치**(소문자 비교)하면 클럽 그룹에서 제외 → common 원문 표시. `50°`는 `°`와 정확 일치가 아니므로 기존대로 클럽 유지. 로직·뷰·나머지 helper 미수정.
2. `app/services/fitting/generate_service.rb` — `system_message`만 수정
   - 스펙 목록 나열에서 단위 괄호 제거: `샤프트 무게(g)/토크(°)/CPM(주파수)` → `샤프트 무게/토크/CPM`
   - 신규 규칙 문구: 스펙 키에 단위 괄호 금지, 단위는 값에 표기(`"샤프트 무게": "68g"`, `"토크": "3.4°"`)
   - 클럽 식별자 접미(`길이(5I)`, `스윙 웨이트(50°)`)는 금지 아님을 명시 — 기존 세트 개별 키 규칙·예시 유지
   - `user_message`·기타 로직·클라이언트·모델·뷰 미수정. AI 실호출 없음.

## 단위 테스트 (Standard — 신규 3건)

- `test/helpers/fittings_helper_test.rb`
  - `{"샤프트 무게(g)"=>"68", "토크(°)"=>"3.4", "로프트(%)"=>"10.5"}` → 전부 common, clubs 비어 있음(가짜 탭 방지 회귀)
  - `길이(5I)`→clubs["5I"], `스윙 웨이트(50°)`→clubs["50°"], `스윙 웨이트(PW)`→clubs["PW"] — 50° 단위 오분류 아님 명시 확인
- `test/services/fitting/generate_service_test.rb` — case11k: "단위 괄호를 넣지 마세요" 규칙·예시·클럽 식별자 예외 문구 단언

## 검증 결과

| 명령 | 결과 |
|---|---|
| `bundle exec rubocop` | 49 files, no offenses |
| `bin/rails test` | 96 runs, 587 assertions, 0 failures, 0 errors, 0 skips (기존 93건 + 신규 3건 green) |
| `bin/rails tailwindcss:build` | Done (미수정, 산출물 정상) |

## 미해결 사항

없음. (기존 저장 데이터에 이미 들어간 `샤프트 무게(g)` 키는 helper 방어로 common 원문 표시되어 무손실 — 마이그레이션 불필요.)

## 킥 포인트 필수화
L148 재작성 — 샤프트 무게·토크·CPM은 기존 "공개 스펙 기준 + 확인 불가 시 생략" 유지, 킥 포인트는 별도 문장으로 "생략하지 말고 각 클럽별 반드시 제시(동일 샤프트 모델 세트는 동일 값)" 명시. 회귀 case11j 신규 추가(기존 case11i 무손상). rubocop no offenses, `bin/rails test` 97 runs / 591 assertions / 0 failures.

## 토크 필수화
L149 재작성 — 생략 허용을 샤프트 무게로 한정하고, 토크는 별도 문장으로 "토크도 생략하지 말고 각 클럽별로 반드시 제시(공개 스펙 기준, 확인 불가 시 추정치 표기 — 스틸 아이언 1.5~2.5° 일반적)" 명시. 회귀 case11m 신규 추가(기존 케이스 무손상). rubocop no offenses, `bin/rails test` 99 runs / 599 assertions / 0 failures.
