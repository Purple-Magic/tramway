# frozen_string_literal: true

ENV['RAILS_ENV'] ||= 'test'

require File.expand_path('dummy/config/environment', __dir__)

require 'spec_helper'
require 'rspec/rails'
require 'view_component/test_helpers'
require 'view_component/system_test_helpers'
require 'capybara/rspec'
require 'faker'
require 'tramway/helpers/navbar_helper'
require 'tramway/navbar'
require 'factory_bot_rails'
require 'database_cleaner/active_record'
require 'support/chrome_storage_reset_patch'
require 'support/web_driver_helper'
require 'support/class_selector_helper'
require 'support/tramway_select_helpers'
require 'support/turbo_stream_from_helper'
require 'fileutils'

FactoryBot.definition_file_paths = [File.expand_path('factories', __dir__)]
FactoryBot.find_definitions

RSpec.configure do |config|
  config.before(:suite) do
    FileUtils.rm_rf(Rails.root.join('tmp/cache/assets'))
  end

  config.use_active_record = false
  config.include ViewComponent::TestHelpers, type: :component
  config.include ViewComponent::SystemTestHelpers, type: :component
  config.include Capybara::RSpecMatchers, type: :component
  config.include Capybara::RSpecMatchers, type: :view
  config.include Capybara::RSpecMatchers, type: :controller
  config.include Capybara::RSpecMatchers, type: :decorator
  config.include FactoryBot::Syntax::Methods
  config.include ClassSelectorHelper
  config.include TramwaySelectHelpers

  config.use_transactional_fixtures = false
end

Capybara.register_driver :headless_chrome do |app|
  Capybara::Selenium::Driver.new(
    app,
    browser: :chrome,
    options: Selenium::WebDriver::Chrome::Options.new(args: %w[headless disable-gpu no-sandbox disable-dev-shm-usage])
  )
end

Capybara.javascript_driver = :headless_chrome
Capybara.enable_aria_label = true

Capybara.register_driver :headless_chrome_mobile do |app|
  mobile_options = Selenium::WebDriver::Chrome::Options.new(args: %w[headless disable-gpu no-sandbox
                                                                     disable-dev-shm-usage])
  mobile_options.add_argument('--window-size=375,812') # iPhone X dimensions

  Capybara::Selenium::Driver.new(
    app,
    browser: :chrome,
    options: mobile_options
  )
end
