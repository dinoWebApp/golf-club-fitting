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
