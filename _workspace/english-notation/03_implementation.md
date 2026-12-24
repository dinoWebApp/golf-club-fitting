# 03 Implementation — 브랜드·스펙 영문 원문 표기 (Standard)

## 변경 파일
1. `app/services/fitting/generate_service.rb` — `system_message`만 수정
   - 표기 규칙 추가(FIT-002, PRD.md §7.3 L190): "브랜드·모델명·스펙 값은 영문 원문 그대로 출력한다(번역·한글 음역 금지 — 예: TaylorMade, Ping, Fujikura Ventus Velocore 6R, Stiff, D2). 스펙 항목명(specs의 키)과 피팅 근거(reason) 서술은 한국어로 한다"
   - JSON 스키마 예시 영문화: `"brand": "TaylorMade"`, `"model_name": "Stealth 2 HD"`, specs 값 `"10.5°"` / `"Fujikura Ventus Velocore 6R"` / `"Stiff"` / `"D2"` — 키(로프트/샤프트/플렉스/스윙 웨이트)는 한국어 유지
   - FIT-005 애프터마켓·스윙 웨이트·완결성 규칙 문구 유지. `user_message`·`request_fitting`·검증 로직·`lib/zai/client.rb`·모델·뷰 미변경
2. `test/services/fitting/generate_service_test.rb` — 신규 회귀 1건 추가
   - `case11e`: `service.send(:system_message)`에 "영문 원문"·"번역·한글 음역 금지" 포함 단언(기존 case11b/c/d와 동일 send 접근)

## 검증 결과
- `bundle exec rubocop` — 47 files inspected, no offenses
- `bin/rails test` — 75 runs, 447 assertions, 0 failures, 0 errors, 0 skips (기존 74 + 신규 1)
- AI 실호출 없음(FakeClient 스텁)
