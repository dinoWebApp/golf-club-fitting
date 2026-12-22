# frozen_string_literal: true

# 디렉터리는 AGENTS.md 컨벤션(app/services/fitting/)을 유지하되,
# PRD §4.2 명세대로 서비스 네임스페이스는 Fittings::GenerateService를 쓴다.
# Zeitwerk의 기본 camelize는 "fitting" → "Fitting"이라 매핑이 필요하다.
# (after_initialize가 아닌 부팅 중에 inflector를 지정해야 로더 setup이 반영한다)
class ApplicationZeitwerkInflector < Zeitwerk::Inflector
  def camelize(basename, _abspath)
    case basename
    when "fitting" then "Fittings"
    else super
    end
  end
end

Rails.autoloaders.each { |loader| loader.inflector = ApplicationZeitwerkInflector.new }
