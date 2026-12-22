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
    TIMEOUT = 60 # AI-004 타임아웃 (PRD §6: 60초)

    # thinking 설정을 상수화한 이유: PRD §6 L136이 "구현 시점 ZAI 공식 문서의
    # thinking/reasoning 파라미터로 반영"을 요구하며, 파라미터 형식이 문서에 따라
    # 바뀔 수 있으므로 한 곳에서만 관리한다.
    THINKING_PARAM = { "type" => "enabled", "value" => THINKING_LEVEL }.freeze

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
        thinking: THINKING_PARAM
      }.to_json
    end
  end
end
