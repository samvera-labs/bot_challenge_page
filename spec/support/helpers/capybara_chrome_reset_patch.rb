# Chrome 158 rejects the origin: '*' that Capybara::Selenium::Driver::ChromeDriver#reset! passes
# to Storage.clearDataForOrigin, so every JS system spec failed in teardown.
# https://github.com/teamcapybara/capybara/issues/2865
#
# Workaround copied from https://github.com/sciencehistory/scihist_digicoll/pull/3741
#
# A fix is already merged on capybara's main branch
# (https://github.com/teamcapybara/capybara/pull/2868), so it should be in the next
# release after 3.40.0. We only apply this patch on capybara versions <= 3.40.0; once
# a newer release is in use the patch is skipped, and this file can be deleted.
require 'capybara'
require 'capybara/selenium/driver'

if Gem::Version.new(Capybara::VERSION) <= Gem::Version.new("3.40.0")
  Capybara::Selenium::Driver::ChromeDriver.prepend(Module.new do
    # remember the app origin before super navigates to about:blank
    def reset!
      @origin_before_reset = begin
        uri = URI.parse(current_url.to_s) if @browser
        "#{uri.scheme}://#{uri.host}:#{uri.port}" if uri&.scheme&.start_with?("http")
      rescue StandardError
        nil
      end

      super
    end

    # Replace the wildcard clear: cookies globally, storage only for the origin the test used.
    def execute_cdp(cmd, params = {})
      return super unless cmd == 'Storage.clearDataForOrigin' && params[:origin] == '*'

      delete_all_cookies
      if @origin_before_reset && storage_types_to_clear.include?('local_storage')
        super(cmd, params.merge(origin: @origin_before_reset, storageTypes: 'local_storage'))
      end
    end
  end)
end
