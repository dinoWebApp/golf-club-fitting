module FittingsHelper
  # 단위 괄호(`샤프트 무게(g)`, `토크(°)`)의 접미가 클럽 식별자가 아니므로(운영 실측 버그 —
  # 가짜 탭 생성) 정확 일치하는 순수 단위는 fail-safe로 common 원문 표시한다(데이터 무손실).
  # 정확 일치만 판정 — `50°` 같은 클럽 식별자는 부분 일치해도 클럽으로 유지.
  UNIT_IDENTIFIERS = %w[g kg mg ° in inch % lbs oz].freeze

  # 상태 배지 공용 색상 — completed=딥그린 / failed=로즈 / pending=스톤
  def status_badge_class(status)
    case status
    when "completed" then "bg-emerald-100 text-emerald-800"
    when "failed" then "bg-rose-100 text-rose-700"
    else "bg-stone-100 text-stone-600"
    end
  end

  # 세트 개별 스펙 키(예: "길이(5I)", "스윙 웨이트(58°)")를 접미 식별자로 분류한다 —
  # UI-002 탭 UX: common(접미 없는 공통 스펙) + clubs(클럽별 그룹). 삽입 순서 보존.
  def grouped_specs(specs)
    common = []
    clubs = {}

    specs.each do |key, value|
      if (match = key.to_s.match(/\A(.+)\(([^()]+)\)\z/)) && UNIT_IDENTIFIERS.exclude?(match[2].downcase)
        identifier = match[2]
        clubs[identifier] ||= []
        clubs[identifier] << [ match[1], value ]
      else
        common << [ key.to_s, value ]
      end
    end

    { common: common, clubs: clubs }
  end

  # 검증 에러가 있는 필드의 입력 스타일 — ERR-INPUT-001 인라인 표시 보조
  def field_class(record, attribute)
    base = "w-full rounded-lg border px-3.5 py-2.5 text-stone-900 placeholder:text-stone-400 focus:outline-none focus:ring-2"
    if record.errors[attribute].present?
      "#{base} border-rose-400 focus:border-rose-500 focus:ring-rose-500/40"
    else
      "#{base} border-stone-300 focus:border-amber-500 focus:ring-amber-500/40"
    end
  end

  def inline_error(record, attribute)
    return if record.errors[attribute].blank?

    content_tag :p, record.errors[attribute].first,
                class: "mt-1 text-xs font-medium text-rose-600", role: "alert"
  end

  # 상세 상단 입력 요약 배지 — FIT-004 재열람 대비 입력값 인용. 첫 배지는 피팅 대상자 이름(INPUT-009)
  def summary_items(session)
    [
      session.golfer_name.presence || "이름 미입력",
      "성별 #{FittingSession::GENDERS[session.gender.presence&.to_sym] || '미입력'}", # INPUT-011 — 기존 행 nil이면 nil.to_sym NoMethodError 방지(gender는 nullable 컬럼)
      "키 #{session.height_cm}cm",
      "몸무게 #{session.weight_kg}kg",
      "나이 #{session.age}세",
      "구력 #{session.golf_experience_years}년",
      "G핸디 #{session.handicap}",
      "구질 #{FittingSession::BALL_FLIGHTS[session.ball_flight.to_sym]}",
      "헤드스피드 #{session.driver_head_speed_mph}mph",
      "볼스피드 #{session.ball_speed_mps.presence || '미입력'} m/s" # 기존 행 호환 — nil이면 폴백 문구
    ]
  end
end
