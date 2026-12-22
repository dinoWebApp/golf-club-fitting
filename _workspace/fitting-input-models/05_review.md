# 05_review.md — FittingSession/ClubFitting 모델 리뷰 (Phase 5, reviewer-lite)

작성: 2026-12-22 / 읽기 전용 리뷰 / git diff HEAD + untracked 4건

## 판정: APPROVED (WARNING 3건 — 코드 수정 불요)

### 4줄 체크리스트

- ① **Rule ID 정합성**: INPUT-001~008 전 항목 일치(7필드 presence+null:false, 130~220/30~180/10~100 only_integer, 구력 0~50·0.5단위, 핸디 -5.0~40.0, 구질 inclusion, 헤드스피드 50~150). FIT-003 position 1~6 + [fitting_session_id, position] 복합 유니크. 상수 BALL_FLIGHTS/STATUSES/CLUB_TYPES가 PRD §9와 문자열까지 정확 일치. §3.3 경계 준수 — 6행 완결(FIT-001)·AI 도메인·컨트롤러 미포함(범위 초과 없음). model_name→club_model_name PRD L64 현행화 + §6 L155 매핑 문구 확인.
- ② **엣지케이스·에러 처리**: nil/빈문자열/공백 전부 필드 단위 차단. BigDecimal 스텝 판정(구력)은 49.5✓/49.4✗/-0.5는 범위 거부로 정확. Float 유입도 Rails 8.1 decimal 캐스트가 scale 1로 반올림 정규화해 무오차(100.1 Float→0.1001e3). specs={} 거부(FIT-002 근거). ClubFitting 단독 생성 차단(belongs_to 필수 검증+DB FK). 단, 아래 WARNING 3건 참조.
- ③ **기존 타입·호출부 영향**: 신규 모델의 호출부 0건(컨트롤러·서비스 미구현 단계). User/AUTH 기존 테스트 21건 회귀 없음(21 runs, 105 assertions PASS 재실행 확인). rubocop 36 files 0 offenses. db/schema.rb와 마이그레이션 완전 일치(decimal 4,1 · status default "pending" · 유니크 인덱스 · FK). dev DB 검증 잔여물 정리 완료(fitting_sessions count 0).
- ④ **판정**: APPROVED — 코드 수정 불요. WARNING은 오케스트레이터 문서·브리핑 조치 사항.

### WARNING (수정 근거 — 코드 변경 아닌 문서/후속 조치)

1. **WARNING** `app/models/fitting_session.rb:45-51` — INPUT-008 스텝 검증기(`driver_head_speed_mph_step_of_tenth`)는 도달 불가. Rails 8.1 decimal 타입이 모든 대입 경로(문자열/Float/BigDecimal)에서 scale 1로 반올림 캐스트하므로 "100.099"→attr 100.1이 되어 스텝 검증이 항상 통과(실측: valid=true). 0.1 단위 자체는 컬럼 scale이 무결성을 보장하므로 Rule 위반 아님 — 향후 Rails 캐스트 동작 변화 대비 방어 코드로 유지 권장.
2. **WARNING** `_workspace/fitting-input-models/03_implementation.md` 경계 검증 기록 — "헤드스피드 ... 100.099✗"는 실제 동작(valid=true, 반올림 후 통과)과 불일치. Phase 7 tester가 이 기록을 근거로 "100.099 거부" 테스트를 작성하면 오탈 판정 발생. 오케스트레이터가 tester 브리핑에 실제 동작(세밀값은 scale 반올림 후 통과)을 반영할 것.
3. **WARNING** (정보) 구력 "49.45" → 49.5 반올림 후 0.5 스텝 통과 — 세밀 입력의 무음 보정이 허용됨. PRD INPUT-005/008 문구("단위 허용")와 상충하지 않고 저장값 무결성은 유지됨. UI 단계에서 number input `step=0.5/0.1` 속성으로 상호 보완 권장.

### 실측 근거 (rails runner, 비영속 + 검증 행 정리)

- 문자열 경계: 구력 49.5✓/49.4✗/50✓/0.4✗/0.5✓, 핸디 -5.0✓/40.0✓/40.1✗, 헤드스피드 49.9✗(범위)/100.1✓/50.0✓/150✓, 키 "130"✓/129.5✗
- 캐스트 정규화: "100.099"/BigDecimal("100.099") → attr 0.1001e3(100.1), "49.45" → 0.495e2(49.5), BigDecimal("49.4") → 스텝 거부 확인
- INPUT-001: 키 nil/""/"  " → blank+not_a_number 필드 에러로 차단, 구질 "  " → blank+inclusion 차단
- 구질 :symbol/문자열 혼용 통과, "banana" 거부. ClubFitting 빈 객체 전 필드 에러, specs={} 거부, position=7 거부
