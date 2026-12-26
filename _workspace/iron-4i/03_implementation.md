# 03 구현 — 아이언 세트 4I~PW 7개 구성 명시

## Diff 요약

### app/services/fitting/generate_service.rb — system_message만 수정
- 세트 개별 스펙 키 규칙의 커버 예시를 "아이언 5~P" → "아이언 4~P"로 갱신
- 신규 문장: "아이언은 4I·5I·6I·7I·8I·9I·PW 7개 전체를 세트 구성으로 제시하고(4번 아이언 포함), 각 클럽의 개별 스펙 키를 모두 제시한다" + 4I 개별 키 예시(`길이(4I)`: "39.0\"", `스윙 웨이트(4I)`: "D2", `CPM(4I)`)
- 기존 개별 키 예시에 `길이(4I)` 추가
- 기존 규칙 전부 유지: 세트 공통 단일 키·영문 원문·애프터마켓 한정·완결성·킥 포인트 필수

### test/services/fitting/generate_service_test.rb — 신규 회귀 1건
- `case11l`: system_message에 "7개"·"4I" 포함 단언 (case11i/j/k 무손상)

## 미변경
user_message / extract_and_validate_clubs / lib/zai/client.rb / 모델 / 뷰 (브리핑 금지 준수)

## 검증 결과
- `bundle exec rubocop`: 49 files inspected, no offenses
- `bin/rails test`: 98 runs, 595 assertions, 0 failures, 0 errors, 0 skips
- AI 실호출 없음 (stub 테스트만)

## Phase 6 반영
WARNING-1: CPM(4I) 262→245(측정 조건에 따른 추정치)로 PRD 예시 정렬. 권고-1: 중복 "예:" 2행을 4I·5I·6I·7I·8I·9I·PW·50°/54°/58° 키를 모두 포함한 단일 예시 행으로 통합. 권고-2: case11l 단언을 "4I·5I·6I·7I·8I·9I·PW" 전체 시퀀스로 강화. rubocop no offenses, `bin/rails test` 98 runs / 595 assertions / 0 failures.
