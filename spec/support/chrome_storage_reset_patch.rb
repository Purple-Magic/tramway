# frozen_string_literal: true

# Capybara 3.40 ends every `reset!` with `Storage.clearDataForOrigin(origin: '*')`, which Chrome 158+ rejects with
# "invalid argument: * is not a valid URL". That call is what used to wipe local/session storage between examples, so
# clear them ourselves (while the page still has an origin) and ignore the rejected final call.
module ChromeStorageResetPatch
  def reset!
    clear_web_storage
    super
  end

  def execute_cdp(cmd, params = {})
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError => e
    raise unless cmd == 'Storage.clearDataForOrigin' && e.message.include?('not a valid URL')
  end

  private

  def clear_web_storage
    return if current_url.to_s.start_with?('about:')

    browser.execute_script('window.localStorage.clear(); window.sessionStorage.clear();')
  rescue Selenium::WebDriver::Error::WebDriverError
    nil
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeStorageResetPatch)
