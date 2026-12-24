# 03 Implementation — 로프트별 스윙 웨이트 (Standard, 절약 모드)

날짜: 2026-12-24

## 변경 파일
1. `app/services/fitting/generate_service.rb` — `system_message`에 로프트별 스윙 웨이트 규칙(2026-12-24 보강) 추가:
   - 여러 로프트를 커버하는 클럽 항목(웨지 세트 등)은 범위(D4~D5) 대신 `스윙 웨이트(50°)`: "D4" 등 로프트별 개별 키로 제시
   - 단일 로프트 클럽은 기존 `스윙 웨이트`: "D2" 유지
   - 기존 스윙 웨이트 문구·FIT-005 애프터마켓 샤프트·영문 원문 표기·완결성 규칙 모두 유지
   - `user_message`/`request_fitting`/완결성 검증/ZAI 클라이언트/모델/뷰 미수정
2. `test/services/fitting/generate_service_test.rb` — 회귀 1건 추가 (case11f):
   - `service.send(:system_message)`에 "로프트별", "스윙 웨이트(58°)" 포함 단언 (case11b~e와 동일 send 접근)

## diff 요약
- generate_service.rb: specs 안내 문단 다음 줄에 규칙 3행 추가(+3줄, 기존 문구는 문장 종결만 소폭 조정 없음 — 기존 행 유지)
- generate_service_test.rb: case11f 테스트 1개 추가(+8줄)

## 검증 결과
- `bundle exec rubocop`: 47 files inspected, no offenses
- `bin/rails test`: 76 runs, 451 assertions, 0 failures, 0 errors, 0 skips (기존 75건 + 신규 1건 전부 green)
- AI 실호출 없음 (테스트는 stub 고정)
