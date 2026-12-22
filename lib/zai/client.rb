# frozen_string_literal: true

require "net/http"
require "json"

module Zai
  # ZAI Chat Completions HTTP 클라이언트 (PRD §6).
  # 키는 Rails credentials에서만 읽는다 (AI-002 — 평문 기록 금지).
  class Client
    MODEL = "glm-5.3-flash" # AI-001 고정 — 변경 금지
    THINKING_LEVEL = "low" # AI-001 고정 — 변경 금지
    DEFAULT_BASE_URL = "https://api.z.ai/api/paas/v4/chat/completions"
    TIMEOUT = 120 # AI-004 타임아웃 (PRD §6: 120초 — FIT-002 상세 생성이 60초 초과 실측으로 변경)

    # thinking 설정을 상수화한 이유: glm-5.3-flash는 thinking이 항상 켜지며 비활성이 불가하다(ZAI 공식 문서).
    # effort는 최상위 reasoning_effort(low/high/max, 기본값 max)로만 지정한다 —
    # thinking 내부 value 필드는 유효하지 않아 무시되고 max로 동작해 생성이 수 분 걸렸던 실측 사례가 있다.
    THINKING_PARAM = { "type" => "enabled" }.freeze

    # 네트워크/타임아웃 오류 (서비스가 ERR-AI-003으로 매핑)
    class ConnectionError < StandardError; end
    # HTTP 4xx/5xx 응답 (서비스가 ERR-AI-004로 매핑 — status는 로그 전용)
    class ApiError < StandardError
      attr_reader :status

      def initialize(status, body = nil)
        @status = status
        super("ZAI API returned #{status}")
      end
    end

    def initialize(api_key: nil, base_url: nil)
      @api_key = api_key || Rails.application.credentials.dig(:zai, :api_key)
      @base_url = base_url || Rails.application.credentials.dig(:zai, :base_url) || DEFAULT_BASE_URL
    end

    def api_key_present?
      @api_key.present?
    end

    # 성공 시 파싱된 응답 바디 해시를 반환한다.
    # 네트워크/타임아웃은 ConnectionError, HTTP 4xx/5xx는 ApiError로 통일 —
    # 서비스가 각각 ERR-AI-003 / ERR-AI-004로 매핑한다.
    def chat(messages:)
      raise ConnectionError, "API key is missing" unless api_key_present?

      uri = URI.parse(@base_url)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == "https"
      http.open_timeout = TIMEOUT
      http.read_timeout = TIMEOUT

      request = Net::HTTP::Post.new(uri.request_uri)
      request["Authorization"] = "Bearer #{@api_key}"
      request["Content-Type"] = "application/json"
      request.body = request_body(messages)

      response = http.request(request)
      raise ApiError.new(response.code.to_i, response.body) unless response.code.to_i.between?(200, 299)

      JSON.parse(response.body)
    rescue Net::OpenTimeout, Net::ReadTimeout, SocketError, Errno::ECONNREFUSED, OpenSSL::SSL::SSLError => e
      raise ConnectionError, e.message
    end

    private

    def request_body(messages)
      {
        model: MODEL,
        messages: messages,
        thinking: THINKING_PARAM,
        reasoning_effort: THINKING_LEVEL # AI-001 thinking low — 최상위 파라미터로만 유효
      }.to_json
    end
  end
end
