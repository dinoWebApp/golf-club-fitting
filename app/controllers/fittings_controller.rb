class FittingsController < ApplicationController
  # 세션 목록(대시보드) — 최신순 고정
  def index
    @fitting_sessions = FittingSession.order(created_at: :desc)
  end

  def new
    @fitting_session = FittingSession.new
  end

  # PRD §4.2: pending 저장 → 백그라운드 실행 예약 → 즉시 상세(pending)로 리다이렉트.
  # AI 호출(37~170초)을 요청 안에서 기다리면 Cloudflare 524가 나므로 예약만 하고 바로 응답한다.
  def create
    @fitting_session = FittingSession.new(fitting_params)

    unless @fitting_session.save
      # ERR-INPUT-001 — 필드 단위 에러와 함께 폼 재렌더
      render :new, status: :unprocessable_content
      return
    end

    FittingGenerationJob.perform_later(@fitting_session)
    redirect_to fitting_url(@fitting_session), notice: "AI 피팅 생성을 시작했습니다."
  end

  def show
    @fitting_session = FittingSession.find(params[:id])
    @club_fittings = @fitting_session.club_fittings.order(:position) # FIT-003
  end

  def destroy
    @fitting_session = FittingSession.find(params[:id])
    @fitting_session.destroy!
    redirect_to root_path, notice: "피팅 세션을 삭제했습니다."
  end

  private

  def fitting_params
    # form_with model: @fitting_session의 실제 인코딩 키는 fitting_session이다 —
    # fitting 키로 읽으면 브라우저 제출이 ParameterMissing 400이 된다(실측 버그).
    params.expect(fitting_session: [ :golfer_name, :gender, :height_cm, :weight_kg, :age, :golf_experience_years,
                                     :handicap, :ball_flight, :driver_head_speed_mph, :ball_speed_mps ])
  end
end
