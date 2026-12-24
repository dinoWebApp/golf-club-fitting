# 05_review.md — 브랜드·스펙 영문 원문 표기 검증 (Standard Phase 5, 절약 모드)

검증일: 2026-12-24 / Reviewer(lite) / 판정: **APPROVED**

## 검증 근거
1. **PRD 정합** — PRD.md:190 FIT-002 표기 규칙(값=영문 원문·번역/음역 금지, specs 키·근거=한국어)과 `generate_service.rb:133-134` 프롬프트 문구가 일치. PRD 구현 전 선반영 확인(문서 현행화 규칙 준수), `_workspace/english-notation/02_prd_update.md` 계획과도 일치.
2. **기존 규칙 무손상** — 스윙 웨이트 지시(`generate_service.rb:146-147`), FIT-005 애프터마켓 한정+순정 금지(`:148-149`), FIT-001 6종 완결 검증(`:83-97`), AI-003 재시도 흐름(`:53-60`) 모두 유지. 애프터마켓 브랜드 예시의 한글 표기(후지쿠라 등, `:148`)는 **허용 브랜드 나열(선택 제약)**이지 출력 표기 지시가 아니므로 신규 표기 규칙과 모순 아님 — 출력 형식은 `:133-134` 규칙 + `:141` 스키마 예시("Fujikura Ventus Velocore 6R")가 결정.
3. **JSON 형식 무훼손** — 스키마 예시는 프롬프트 내 문자열(파싱 대상 아님). `extract_and_validate_clubs`는 specs Hash 여부·brand/model_name/reason presence만 검사하며 표기와 무관. 키(로프트/샤프트/플렉스/스윙 웨이트)는 한국어 유지.
4. **단위 테스트** — case11e가 프롬프트의 "영문 원문"/"번역·한글 음역 금지" 문구를 단언(회귀 가드 유효). case11b(프라이버시)·c(스윙 웨이트)·d(애프터마켓) 원본 유지 확인.
5. **전체 회귀** — `bin/rails test`: **75 runs, 447 assertions, 0 failures, 0 errors, 0 skips** / `bundle exec rubocop`: 47 files, **no offenses**. AI 실호출 없음(FakeClient stub + system_message 문자열 직접 검증).
6. **범위 준수** — 서비스 파일은 system_message 블록만 변경. PRD.md(문서 선반영)·.zcode/progress.json(하네스 상태)은 파이프라인 허용 산출물.

## 경미 관찰(WARNING, 수정 불요)
- `generate_service.rb:148` 애프터마켓 브랜드 예시가 한글 음역(후지쿠라, 트루템퍼 등)인 점은 표기 규칙과 스타일상 불일치. LLM 혼동 가능성은 `:133-134` 규칙과 `:141` 영문 예시가 상쇄하므로 현행 유지 허용. 후속 작업 시 예시를 영문 원문으로 맞추는 수준의 개선 여지.
