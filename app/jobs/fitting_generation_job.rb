# Cloudflare 프록시 타임아웃(~100초)이 AI 생성 시간(37~170초)보다 짧아
# 요청 스레드에서 기다리면 524가 나므로 예약·즉시응답 구조로 전환했다.
class FittingGenerationJob < ApplicationJob
  # 큐잉 후 세션이 삭제되었으면 재시도해도 무의미하므로 조용히 폐기한다
  discard_on ActiveJob::DeserializationError

  def perform(fitting_session)
    # 서비스가 흡수하지 못한 예외(예: 2xx 비-JSON 바디의 JSON::ParserError)라도
    # pending 고착 없이 반드시 failed로 종료해야 한다 — 비동기 전환으로 실패가
    # 사용자 눈에 보이는 화면(pending 스피너)에 직결되기 때문이다(Phase 6 안전망).
    Fittings::GenerateService.call(fitting_session)
    fitting_session.reload
    # completed/failed 어느 쪽이든 pending 화면에 refresh 스트림을 발행해 자동 반영
    fitting_session.broadcast_refresh
  rescue StandardError => e
    fitting_session.update!(status: :failed,
                            error_message: Fittings::GenerateService::ERR_MESSAGES.fetch(:parse_failed))
    fitting_session.broadcast_refresh
    Rails.logger.error("[FittingGenerationJob] 세션 #{fitting_session.id} 처리 실패: #{e.class} #{e.message}")
  end
end
