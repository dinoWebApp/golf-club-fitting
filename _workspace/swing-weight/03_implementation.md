# 03_implementation.md — 스윙 웨이트 프롬프트 추가 (Standard, Developer)

## 변경 파일
1. `app/services/fitting/generate_service.rb` — `system_message`만 수정
   - JSON 스키마 specs 예시에 `"스윙 웨이트": "D2"` 추가 (PRD §6 L157 동일 형태)
   - specs 안내 문구에 "스윙 웨이트" 추가 + "D2·C9 같은 밸런스 지표로 각 클럽마다 가급적 반드시 담으세요(클럽 특성상 판단이 어려운 경우 생략 가능)" — 완화 표현 유지, 검증 로직 무변경
2. `test/services/fitting/generate_service_test.rb` — 신규 회귀 1건 추가
   - `case11c`: `service.send(:system_message)`에 "스윙 웨이트" 포함 단언 (case11b와 동일 send 접근)

## 무변경 (브리핑 지시 준수)
user_message, request_fitting, 서비스 나머지, lib/zai/client.rb, 모델, 뷰, INPUT/FIT 검증 로직

## 검증 결과
- `bundle exec rubocop`: 47 files inspected, no offenses
- `bin/rails test`: **73 runs, 439 assertions, 0 failures, 0 errors, 0 skips** (기존 72 + 신규 1)
- AI 실호출 없음 (stub만 사용)

## 미해결 사항
없음. Reviewer 검증 대기.

## 샤프트 한정(FIT-005) 반영 (2026-12-24, Standard)

- `app/services/fitting/generate_service.rb` — system_message에 애프터마켓 피팅샤프트 한정 규칙(브랜드 예시 9개 + 순정·스톡 금지) 및 근거 서술 강화(플렉스·중량·킥포인트 vs 입력값) 추가, 스키마 예시 `"샤프트": "후지쿠라 벨로코어 6R"` 교체. user_message/request_fitting/완결성 검증/ZAI 클라이언트/뷰는 미수정.
- `test/services/fitting/generate_service_test.rb` — case11d 회귀 1건 신규("애프터마켓"·금지 문구 단언).
- 검증: rubocop 47 files no offenses, bin/rails test 74 runs / 443 assertions / 0 failures (AI 실호출 없음).
