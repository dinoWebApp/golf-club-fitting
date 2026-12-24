# 05_review.md — 로프트별 스윙 웨이트 리뷰 (Standard Phase 5, 절약 모드)

일시: 2026-12-24 / 리뷰어: golf-club-fitting-reviewer-lite (읽기 전용)
대상: `app/services/fitting/generate_service.rb` system_message + case11f

## 판정: APPROVED

- **Rule ID 정합성**: 프롬프트 148-149행 규칙이 PRD §7.3 FIT-002 보강(범위 표기 금지·로프트별 개별 키 `스윙 웨이트(50°): D4` 형식·단일 로프트 기존 `스윙 웨이트: D2` 유지)와 일치. 02_prd_update.md와도 상호 일치
- **엣지케이스·에러 처리**: JSON-only 강제 문구(132행)·영문 원문 표기(133-134행, 키=한국어/값=영문)·애프터마켓 샤프트(150-151행) 무충돌 유지. FIT-001 완결성·AI-003 재시도 로직 system_message 외 무변경
- **기존 타입·호출부 영향**: `_club_fitting.html.erb` 15-18행 specs.each key→행 라벨 구조로 `스윙 웨이트(58°)` 자연 렌더링, 단일 스윙 웨이트 행과 공존 — UI 무변경 정당. 76 runs / 451 assertions / 0 failures, rubocop 0 offenses, AI 실호출 없음(FakeClient 스텁, 0.94초 완주)
- **판정: APPROVED**

## 비고 (수정 불요)
1. case11f가 case11e 앞에 삽입돼 테스트 네이밍 순서(f→e)가 어긋남 — 기능 무관, 컨벤션 수준
2. case11f 첫 단언 "로프트별"은 다소 일반적 문구이나 "스윙 웨이트(58°)" 예시 키 단언이 구체 가드를 보완 — 충분

## 검증 근거
1. PRD 정합: 워크트리 PRD.md §7.3 FIT-002(2026-12-24 보강 문구)와 프롬프트 문구·예시 키 일치, 범위(D4~D5) 금지 표현 공유
2. 충돌 없음: diff 기준 system_message 외 서비스 로직(persist/fail_with/재시도) 불변, 기존 규칙 문구 전수 잔존
3. UI: specs 해시를 2열 행 단위 렌더링(key→th, value→td) — 개별 키가 각 행으로 표시, escape 이슈 없음(° 유니코드)
4. 테스트: case11f 신규 8행, case11b~e 내용 무손상(삽입만)
5. 회귀: bin/rails test 76 runs / 0 failures / 0 errors, rubocop 47 files no offenses
6. 범위: app 코드 변경은 system_message 내부 3행(말미 마침표 전환 포함) + 테스트 8행뿐. PRD/progress/delegation log는 하네스 문서로 범위 외
