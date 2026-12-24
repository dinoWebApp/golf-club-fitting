# 05_review.md — 세트 구성 클럽별 스펙 규칙 리뷰 (Standard Phase 5, 절약 모드)

일시: 2026-12-24 / 검증자: golf-club-fitting-reviewer-lite (읽기 전용)
대상: git diff HEAD — `app/services/fitting/generate_service.rb` (system_message), `test/services/fitting/generate_service_test.rb` (case11f 갱신·case11g 추가), PRD.md §7.3 L190

## 판정: APPROVED

- ① Rule ID 정합: 확장 규칙이 PRD §7.3 L190(FIT-002 세트 일반 규칙)·02_prd_update.md 계획과 문구·예시(`길이(5I): 38.5"`, `스윙 웨이트(PW): D2.5`, 공통 스펙 단일 키)까지 일치. 키=한국어(길이/스윙 웨이트/라이)+클럽 식별자 괄호, 값=영문 원문 표기 규칙과 충돌 없음(기존 `스윙 웨이트(50°)` 관례와 동일). FIT-005 애프터마켓·스윙 웨이트 밸런스 지표·FIT-001 6종 완결·AI-003 재시도·JSON-only 강제 문구 전부 무손상, 단일 클럽 기존 형식 유지로 하위 호환.
- ② 엣지케이스·에러 처리: 개별 키도 specs 해시 내 항목이라 기존 `specs.is_a?(Hash)`·presence 검증 그대로 통과. UI는 `specs.each` 행 단위 렌더링이라 `길이(5I)`가 행 라벨로 자연 표시·단일 키 행과 공존(ERB 자동 이스케이프로 `38.5"` 값 안전). 비차단 관찰 1건: system_message 예시의 인치 표기 `\"`가 렌더링 시 `"38.5""`(따옴표 연속)로 보임 — 모델 의도 이해·JSON 출력 이스케이프·AI-003 재시도로 흡수 가능한 경미한 프롬프트 표기 문제.
- ③ 기존 타입·호출부 영향: service diff는 system_message 2행 교체·3행 추가뿐(스키마·저장·검증 경로 무변경). 테스트는 case11f 단언 교체(삭제된 "로프트별" 문구 → "개별 스펙 키") + case11g 신규(길이(5I)/길이(PW)/스윙 웨이트(PW)/라이(5I) 회귀 가드)로 브리핑 범위 정확, case11b~e 무손상. case11g가 case11f·case11e 사이에 배치된 것은 정렬 관례 경미 이탈(기능 영향 없음).
- ④ 판정: APPROVED — bin/rails test 77 runs / 0 failures / 0 errors / 0 skips, rubocop 47 files no offenses, AI 실호출 없음(FakeClient 스텁 전용).

## 근거 요약
- 생성 서비스: app/services/fitting/generate_service.rb:148-150 (세트 개별 스펙 키 규칙 + 예시 + 공통 스펙 단일 키/단일 클럽 기존 형식 유지)
- 테스트: test/services/fitting/generate_service_test.rb:180-196 (case11f 갱신, case11g 신규)
- PRD: PRD.md:190 (FIT-002 세트 확장 문구 — 서비스 프롬프트와 정합)
- UI: app/views/fittings/_club_fitting.html.erb:15-20 (specs each 행 렌더링 — 무변경 확인)
