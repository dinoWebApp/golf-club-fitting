class FittingsController < ApplicationController
  # 세션 목록(대시보드) — 최신순 고정
  def index
    @fitting_sessions = FittingSession.order(created_at: :desc)
  end

  def new
    @fitting_session = FittingSession.new
  end

  # PRD §4.2: pending 저장 → GenerateService 동기 실행 → 결과 상태로 분기 리다이렉트
  def create
    @fitting_session = FittingSession.new(fitting_params)

    unless @fitting_session.save
      # ERR-INPUT-001 — 필드 단위 에러와 함께 폼 재렌더
      render :new, status: :unprocessable_content
      return
    end

    Fittings::GenerateService.call(@fitting_session)
    @fitting_session.reload

    # status는 해시 상수 기반 문자열이라 Rails enum 술어가 없다
    if @fitting_session.status == "completed"
      redirect_to fitting_url(@fitting_session), notice: "피팅이 완료되었습니다."
    else
      # failed 상세에서 error_message를 표시한다(PR §4.2)
      redirect_to fitting_url(@fitting_session)
    end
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
    params.expect(fitting_session: [ :golfer_name, :height_cm, :weight_kg, :age, :golf_experience_years,
                                     :handicap, :ball_flight, :driver_head_speed_mph ])
  end
end
