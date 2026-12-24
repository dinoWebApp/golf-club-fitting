# 05_review.md — 스윙 웨이트 프롬프트 추가 리뷰 (Standard Phase 5, 절약 모드)

리뷰어: golf-club-fitting-reviewer-lite / 2026-12-23
대상: git diff HEAD — `app/services/fitting/generate_service.rb`(system_message 2줄), `test/services/fitting/generate_service_test.rb`(case11c), `PRD.md`(§6 L157·§7.3 L190)

## 판정: APPROVED

- **① Rule ID 정합**: 프롬프트 스키마 예시 `"스윙 웨이트": "D2"`(generate_service.rb:139)가 PRD §6 L157과 동일, 안내 문구(144~145행)도 FIT-002 L190 항목 나열과 일치. FIT-001/AI-003/AI-002 불변 확인.
- **② 엣지케이스·에러 처리**: specs 검증은 기존 `is_a?(Hash)` 규칙 유지(93행) — 스윙 웨이트 누락이 세션 실패로 이어지지 않음(완화 표현 "가급적 반드시…생략 가능"과 설계 의도 A안 정합). case1이 스윙 웨이트 없는 specs로 성공하는 것이 그 증명. AI-003 재시도 흐름 무영향.
- **③ 기존 타입·호출부 영향**: `_club_fitting.html.erb:15` `specs.each`가 해시 전 키를 자동 렌더링 — 뷰 무변경으로 표시 경로 커버. 서비스·클라이언트·모델·뷰 무변경(범위 준수). 테스트 73 runs / 0 failures, rubocop 47 files no offenses, FakeClient 스텁으로 AI 실호출 없음.
- **④ 판정: APPROVED**

## 비고 (경미, 수정 불요)
- case11c는 `assert_includes system_message, "스윙 웨이트"` 단일 단언으로 전체 제거 회귀는 잡지만, 스키마 예시(139행)가 남은 채 안내 문구(145행)만 삭제되는 부분 회귀는 놓친다. 스키마 예시가 지시의 핵심 운반체이므로 현재 변경 의도에는 충분 — 향후 문구 정교화 시 `"가급적 반드시"` 등 문구 단위 단언으로 강화 여지.

---

## 샤프트 한정(FIT-005) 리뷰

리뷰어: golf-club-fitting-reviewer-lite / 2026-12-24
대상: git diff HEAD — `app/services/fitting/generate_service.rb`(system_message 내 2행 교체+5행 추가), `test/services/fitting/generate_service_test.rb`(case11d 신규), `PRD.md`(§7.3 L193 신설), `AGENTS.md`(FIT-004/005 행), workspace 문서

## 판정: APPROVED

- **① Rule ID 정합**: 프롬프트 규칙이 PRD §7.3 L193(FIT-005)과 일치 — 애프터마켓 피팅샤프트 한정+브랜드 예시, 순정·스톡(OEM 번들) 제외 금지 문구, "헤드는 자유·샤프트만 한정" 명시, 샤프트 선택 근거(플렉스·중량·킥포인트 vs 헤드스피드·구력·구질) 서술 요구. 프롬프트 수준 유도(응답 형식 검증 미강제)도 PRD 명기와 동일 설계. AGENTS.md FIT 표 보강(FIT-004 누락 보완 포함) 정합.
- **② 엣지케이스·에러 처리**: 스키마 예시 값 교체(`"샤프트": "..."` → `"후지쿠라 벨로코어 6R"`)는 프롬프트 내 예시 문자열일 뿐 — `extract_and_validate_clubs`의 `c["specs"].is_a?(Hash)`·brand/model_name/reason presence·club_type 검증은 값 타입을 개별 검사하지 않아 영향 없음(93~96행). FIT-001 6종 완결성·AI-003 1회 재시도·ERR-AI 흐름·RecordInvalid→parse_failed 경로 코드 미변경. JSON-only 강제 문구가 프롬프트 선두에 유지되어 규칙 추가가 응답 형식 지시를 훼손하지 않고, 브랜드 예시는 스키마 블록 뒤 규칙 문장의 괄호 예시로 형식 지시와 분리됨.
- **③ 기존 타입·호출부 영향**: 서비스 diff는 system_message heredoc 내부에 한정 — user_message/request_fitting/persist/ZAI 클라이언트/모델/뷰 무변경(범위 준수). 스윙 웨이트 안내 문구(FIT-002, 145행) 유지 확인. case11b(프라이버시)·case11c(스윙 웨이트) 무손상, case11d는 "애프터마켓"·"절대 제시하지 마세요" 단언으로 프롬프트 문구 제거 시 실패하는 회귀 가드(FakeClient 스텁, AI 실호출 없음). bin/rails test 74 runs / 443 assertions / 0 failures / 0 errors, rubocop 47 files no offenses.
- **④ 판정: APPROVED**

## 비고 (경미, 수정 불요)
- case11d도 case11c와 같이 문구 단위 단언이라 브랜드 예시 나열만 조정되는 부분 회귀는 잡지 못한다. FIT-005의 핵심 운반체는 "애프터마켓 한정+순정 금지" 두 문장이므로 현재 변경 의도에는 충분.
- 후지쿠라 벨로코어 6R은 실재하는 애프터마켓 샤프트+플렉스 표기로 예시 값으로 적절. 응답을 해당 모델로 고정하는 힘은 없음(예시일 뿐) — FIT-002·FIT-005 모두 실제 추천 다양성은 프롬프트 유도 한계 내용용이며 PRD가 이를 명시적으로 수용함(텍스트 판별 한계).
