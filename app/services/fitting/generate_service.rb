# frozen_string_literal: true

module Fittings
  # 피팅 세션 생성 서비스 (PRD §4.2 2단계).
  # 예외를 밖으로 던지지 않고 세션 status/error_message로 결과를 전달한다 —
  # 컨트롤러가 reload 후 상태만 판단하면 되는 PRD §4.2 처리 흐름과 일치.
  class GenerateService
    ERR_MESSAGES = {
      missing_key: "AI 설정이 없습니다. credentials를 확인하세요", # ERR-AI-001
      parse_failed: "피팅 생성에 실패했습니다. 다시 시도해 주세요", # ERR-AI-002
      connection: "AI 서버에 연결할 수 없습니다. 다시 시도해 주세요", # ERR-AI-003
      api_error: "피팅 생성에 실패했습니다" # ERR-AI-004
    }.freeze

    RESULT_SUCCESS = :success
    RESULT_FAILURE = :failure

    def self.call(session)
      new(session).call
    end

    def initialize(session)
      @session = session
      @client = Zai::Client.new
    end

    # 반환값: RESULT_SUCCESS / RESULT_FAILURE — 컨트롤러는 session.reload 후
    # status만 보면 되므로 성공/실패 신호만 돌려준다.
    def call
      return fail_with(:missing_key, record_ai_model: false) unless @client.api_key_present?

      response = attempt_with_retry
      clubs = extract_and_validate_clubs(response)
      return fail_with(:parse_failed) if clubs.nil?

      persist(clubs)
      RESULT_SUCCESS
    rescue Zai::Client::ConnectionError => e
      # AI-004: 원문 예외를 화면에 노출하지 않고 로그에만 남긴다
      Rails.logger.error("[Fittings::GenerateService] connection error: #{e.class} #{e.message}")
      fail_with(:connection)
    rescue Zai::Client::ApiError => e
      Rails.logger.error("[Fittings::GenerateService] api error: status=#{e.status}")
      fail_with(:api_error)
    rescue ActiveRecord::RecordInvalid => e
      # AI 응답이 모델 검증(specs 등)을 통과 못하면 파싱 실패로 간주해 재시도/failed 흐름으로 처리
      Rails.logger.warn("[Fittings::GenerateService] record invalid: #{e.message}")
      fail_with(:parse_failed)
    end

    private

    # AI-003: 응답 파싱/완결성 실패 시 동일 요청 1회만 재시도
    def attempt_with_retry
      first = request_fitting
      return first if valid_response?(first)

      Rails.logger.warn("[Fittings::GenerateService] invalid response — retrying once")
      request_fitting
    end

    def request_fitting
      # role/content 해시 배열로 감싸지 않으면 API가 400을 반환한다(문자열 배열은 스키마 위반)
      @client.chat(messages: [
                     { role: "system", content: system_message },
                     { role: "user", content: user_message }
                   ])
    end

    def valid_response?(response)
      !extract_and_validate_clubs(response).nil?
    end

    # 코드펜스(```json 등) 제거 방어 파싱 + FIT-001 6종 완결성 검증.
    # 유효하면 clubs 배열(해시), 무효하면 nil을 반환한다.
    def extract_and_validate_clubs(response)
      content = response.dig("choices", 0, "message", "content")
      return nil if content.blank?

      json_text = content.strip.sub(/\A```(?:json)?\s*/m, "").sub(/```\s*\z/m, "")
      parsed = JSON.parse(json_text)
      clubs = parsed["clubs"]
      return nil unless clubs.is_a?(Array) && clubs.size == 6

      club_types = ClubFitting::CLUB_TYPES.keys.map(&:to_s)
      return nil unless clubs.map { |c| c["club_type"] }.sort == club_types.sort

      valid = clubs.all? do |c|
        # specs는 show 화면에서 each 순회 대상 — 비해시(문자열 등)면 completed 저장 후
        # 상세 화면 500이 발생하므로 여기서 거부해 AI-003 재시도→failed 흐름으로 유도(AI-005).
        # 빈 해시 {}는 ClubFitting의 specs presence 검증(FIT-002)과 정합하게 "스펙 없음"으로
        # 보아 거부 — create!의 RecordInvalid가 parse_failed→재시도→failed로 처리한다.
        c["specs"].is_a?(Hash) &&
          c["brand"].present? && c["model_name"].present? && c["reason"].present? &&
          c["club_type"].in?(club_types)
      end
      valid ? clubs : nil
    rescue JSON::ParserError
      nil
    end

    # 성공: 6행 트랜잭션 저장 + completed (FIT-003 position은 CLUB_TYPES 고정 순서)
    def persist(clubs)
      @session.transaction do
        clubs.each do |club|
          type = club["club_type"]
          @session.club_fittings.create!(
            club_type: type,
            brand: club["brand"],
            club_model_name: club["model_name"], # PRD §3.1 L64: model_name → club_model_name 매핑
            specs: club["specs"] || {},
            reason: club["reason"],
            position: ClubFitting::CLUB_TYPES.keys.index(type.to_sym) + 1
          )
        end
        @session.update!(status: :completed, ai_model: Zai::Client::MODEL, error_message: nil) # AI-006
      end
    end

    # 실패 공통 처리. record_ai_model: 재현성(AI-006) 관점에서 실패 시에도
    # 어떤 모델로 시도했는지 기록한다 — 단, 키 미설정은 호출 전 종료라 기록하지 않는다.
    def fail_with(key, record_ai_model: true)
      attrs = { status: :failed, error_message: ERR_MESSAGES.fetch(key) }
      attrs[:ai_model] = Zai::Client::MODEL if record_ai_model
      @session.update!(attrs)
      RESULT_FAILURE
    end

    def system_message
      <<~PROMPT
        당신은 골프 클럽 피팅 전문가입니다. 사용자 입력을 분석해 드라이버/우드/유틸리티/아이언/웨지/퍼터 6종을 피팅해 주세요.
        반드시 아래 JSON 스키마만을 출력하고, JSON 외의 설명·코드펜스는 절대 포함하지 마세요.
        표기 규칙(FIT-002): 브랜드·모델명·스펙 값은 영문 원문 그대로 출력한다(번역·한글 음역 금지 — 예: TaylorMade, Ping, Fujikura Ventus Velocore 6R, Stiff, D2).
        스펙 항목명(specs의 키)과 피팅 근거(reason) 서술은 한국어로 한다.
        {
          "clubs": [
            {
              "club_type": "driver | fairway_wood | utility | iron | wedge | putter",
              "brand": "TaylorMade",
              "model_name": "Stealth 2 HD",
              "specs": { "로프트": "10.5°", "샤프트": "Fujikura Ventus Velocore 6R", "플렉스": "Stiff", "스윙 웨이트": "D2", "...": "..." },
              "reason": "입력값을 인용한 상세·전문적인 피팅 근거 서술"
            }
          ]
        }
        specs는 각 클럽의 상세 스펙(로프트/라이/샤프트/플렉스/길이/그립/스윙 웨이트/샤프트 무게/토크/킥 포인트는 High Tip/Mid Tip/Low Tip 등 영문 원문/CPM 등)을 해시로 담고,
        스펙 키에는 단위 괄호를 넣지 마세요 — 단위는 값에 표기합니다(예: "샤프트 무게": "68g", "토크": "3.4°" — 키 "샤프트 무게(g)"·"토크(°)" 금지). 단, 클럽 식별자 접미는 금지가 아니다 — 아래 세트 개별 키 규칙("길이(5I)", "스윙 웨이트(50°)" 등)은 그대로 유지합니다.
        스윙 웨이트는 D2·C9 같은 밸런스 지표로 각 클럽마다 가급적 반드시 담으세요(클럽 특성상 판단이 어려운 경우 생략 가능).
        샤프트 정량 스펙(샤프트 무게)은 추천한 애프터마켓 피팅샤프트의 공개 스펙 기준으로 제시하고, 공개 스펙을 확인할 수 없는 항목은 추측으로 채우지 말고 생략하세요.
        토크도 생략하지 말고 각 클럽별로 반드시 제시하세요 — 추천 샤프트의 공개 스펙 기준, 공개 스펙이 확인되지 않으면 통상 범위의 추정치임을 표기하세요(스틸 아이언 샤프트는 1.5~2.5° 범위가 일반적).
        단, 킥 포인트는 생략하지 말고 각 클럽별로 반드시 제시하세요. 세트가 동일 샤프트 모델이면 모든 클럽에 동일 값을 제시합니다(샤프트 설계 속성).
        CPM은 각 클럽(샤프트+길이 조합)마다 반드시 제시한다(길이가 짧아질수록 주파수가 올라가므로 클럽별로 다르다). 클램프 길이·측정 조건에 따라 달라지는 추정치이므로 "측정 조건에 따른 추정치"임을 표기해 실측처럼 서술하지 마세요.
        세트 개별 스펙 키 규칙(2026-12-24 보강, 2026-12-26 확장): 한 클럽 항목이 여러 개별 클럽을 커버하는 경우(웨지 50°/54°/58°, 아이언 4~P 등) 길이·스윙 웨이트·라이·토크·CPM·킥 포인트 등 클럽별로 달라지는 스펙은 모두 범위(D4~D5)나 대표값으로 묶지 말고 클럽별 개별 스펙 키로 각각 제시한다 —
        아이언은 4I·5I·6I·7I·8I·9I·PW 7개 전체를 세트 구성으로 제시하고(4번 아이언 포함), 각 클럽의 개별 스펙 키를 모두 제시한다.
        예: "길이(4I)": "39.0\"", "스윙 웨이트(4I)": "D2", "CPM(4I)": "245(측정 조건에 따른 추정치)", "길이(5I)": "38.5\"", "스윙 웨이트(5I)": "D2", "토크(5I)": "3.4", "CPM(5I)": "258(측정 조건에 따른 추정치)", "킥 포인트(5I)": "High Tip", "길이(6I)": "38.0\"", "CPM(6I)": "263(측정 조건에 따른 추정치)", "길이(7I)": "37.5\"", "길이(8I)": "37.0\"", "길이(9I)": "36.5\"", "길이(PW)": "36.0\"", "스윙 웨이트(PW)": "D2.5", "스윙 웨이트(50°)": "D4", "스윙 웨이트(54°)": "D5", "스윙 웨이트(58°)": "D6", "라이(5I)": "60.5°".
        세트 공통으로 동일한 스펙(샤프트·플렉스·그립 등)은 기존처럼 단일 키("샤프트": "...") 하나로 한다. 단일 클럽(드라이버·퍼터 등)은 기존 형식("스윙 웨이트": "D2")을 유지한다.
        샤프트는 반드시 애프터마켓 피팅샤프트만 추천하세요(예: 후지쿠라, 미쓰비시케미컬, Project X, KBS, N.S.프로, 트루템퍼, 에어로테크, UST 마미야, 그래파이트디자인 등).
        클럽 순정·스톡(OEM 번들) 샤프트는 절대 제시하지 마세요. 헤드(브랜드·모델) 추천은 기존과 같이 자유이며 샤프트만 한정합니다.
        reason은 성별/키/몸무게/나이/구력/G핸디/구질/헤드스피드/볼 스피드를 직접 인용해 왜 이 스펙을 피팅했는지 상세히 서술하고,
        성별은 여성이면 여성용 경량 샤프트·경량 헤드 선택 등 성별에 맞는 클럽 사양 판단에 활용했음을 명시하세요.
        볼 스피드는 거리·샤프트 무게·로프트 산정의 핵심 지표임을 명시하세요.
        샤프트 선택 근거(플렉스·중량·킥포인트가 헤드스피드·구력·구질 등 입력값과 어떻게 맞는지)를 반드시 함께 서술하세요.
      PROMPT
    end

    def user_message
      <<~PROMPT
        다음 골퍼 정보로 6종 클럽을 피팅해 주세요.
        - 성별: #{FittingSession::GENDERS[@session.gender.presence&.to_sym] || @session.gender}
        - 키: #{@session.height_cm}cm
        - 몸무게: #{@session.weight_kg}kg
        - 나이: #{@session.age}세
        - 구력: #{@session.golf_experience_years}년
        - G핸디: #{@session.handicap}
        - 구질: #{FittingSession::BALL_FLIGHTS[@session.ball_flight.to_sym] || @session.ball_flight}
        - 드라이버 헤드 스피드: #{@session.driver_head_speed_mph}mph
        - 볼 스피드: #{@session.ball_speed_mps} m/s
      PROMPT
    end
  end
end
