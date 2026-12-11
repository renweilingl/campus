require_relative "boot"

require "rails/all"

# 微信支付回调要拿原始 body 验签，必须在 Grape 解析之前截住，所以显式 require：
# 不能指望 Zeitwerk 在 middleware 配置（boot 阶段）时去 autoload。
require_relative "../lib/raw_body_capture"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Campus
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # 订单时间、营业时段判断、微信支付 time_expire 全部按北京时间算。
    # 库里统一存 UTC，读出来按 +08:00 展示，避免"现在是否营业"差 8 小时。
    config.time_zone = "Asia/Shanghai"
    config.active_record.default_timezone = :utc

    # 放在最前面：Grape 之前的任何解析都还没读过 body
    config.middleware.insert_before 0, RawBodyCapture

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
