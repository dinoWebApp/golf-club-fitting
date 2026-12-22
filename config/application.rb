require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module GolfClubFitting
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # 한국어 UI 컨벤션 — l 헬퍼의 기본 날짜/시간 포맷을 한국어로 유지
    config.i18n.default_locale = :ko

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # l 헬퍼 표시 시간을 한국시간으로 — 기본 UTC는 사용자 시간대와 불일치(사용자 보고 버그)
    config.time_zone = "Seoul"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
