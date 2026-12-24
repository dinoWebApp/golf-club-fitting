# 03 Implementation — 아이언 세트 클럽별 길이·스윙 웨이트 (Standard, 절약 모드)

## Diff 요약
1. `app/services/fitting/generate_service.rb` — `system_message`만 수정.
   - 기존 "로프트별 스윙 웨이트 규칙" 2줄을 "세트 개별 스펙 키 규칙"으로 확장·통합:
     - 여러 개별 클럽 커버 항목(웨지 50°/54°/58°, 아이언 5~P)의 길이·스윙 웨이트·라이 등은 클럽별 개별 스펙 키로 제시 — 예: `"길이(5I)": "38.5\""`, `"길이(PW)": "36.0\""`, `"스윙 웨이트(PW)": "D2.5"`, `"스윙 웨이트(50°)": "D4"`, `"라이(5I)": "60.5°"`
     - 세트 공통 스펙(샤프트·플렉스·그립)은 단일 키 유지, 단일 클럽은 기존 형식 유지
   - 영문 표기 규칙 / FIT-005 애프터마켓 / FIT-001 완결성 / JSON-only 강제 전부 유지
   - `user_message`·`request_fitting`·검증 로직·client·모델·뷰 미수정
2. `test/services/fitting/generate_service_test.rb`
   - 신규 `case11g`: 세트 개별 키 규칙 핵심 문구(`길이(5I)`/`길이(PW)`/`스윙 웨이트(PW)`/`라이(5I)`) 포함 단언
   - 기존 `case11f`는 삭제된 "로프트별" 문구를 단언하고 있어 신규 일반 규칙 문구(`개별 스펙 키`)로 갱신(중복 통합에 따른 자연 흡수)

## 검증 결과
- `bundle exec rubocop`: 47 files inspected, no offenses
- `bin/rails test`: 77 runs, 459 assertions, 0 failures, 0 errors, 0 skips (기존 76 + 신규 1)
- AI 실호출 없음 (stub만 사용)

## 미해결 사항
- 없음
