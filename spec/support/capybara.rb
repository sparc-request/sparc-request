# Copyright © 2011-2022 MUSC Foundation for Research Development~
# All rights reserved.~

# Redistribution and use in source and binary forms, with or without modification, are permitted provided that the following conditions are met:~

# 1. Redistributions of source code must retain the above copyright notice, this list of conditions and the following disclaimer.~

# 2. Redistributions in binary form must reproduce the above copyright notice, this list of conditions and the following~
# disclaimer in the documentation and/or other materials provided with the distribution.~

# 3. Neither the name of the copyright holder nor the names of its contributors may be used to endorse or promote products~
# derived from this software without specific prior written permission.~

# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING,~
# BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT~
# SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL~
# DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS~
# INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR~
# TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.~

require 'selenium/webdriver'

Capybara.disable_animation = true

Capybara.default_max_wait_time = 5

Capybara.register_driver :firefox_headless do |app|
  options = ::Selenium::WebDriver::Firefox::Options.new

  if ENV['MOZ_HEADLESS']
    options.args << '--headless'
  end

  if ENV['SELENIUM_REMOTE_URL']
    # Firefox runs in the selenium container (see docker-compose.yml), so it
    # has to reach this container's test server over the Docker network.
    Capybara::Selenium::Driver.new(app, browser: :remote, url: ENV['SELENIUM_REMOTE_URL'], options: options)
  else
    Capybara::Selenium::Driver.new(app, browser: :firefox, options: options)
  end
end

if ENV['SELENIUM_REMOTE_URL']
  Capybara.server_host = '0.0.0.0'
  Capybara.server_port = ENV.fetch('CAPYBARA_SERVER_PORT', 3010).to_i
  # Use this container's IP, not its compose name: Ruby's URI parser rejects
  # hostnames with underscores (sparc_web), which breaks referrer-based checks
  # like ApplicationHelper#in_dashboard?.
  Capybara.app_host    = "http://#{ENV.fetch('CAPYBARA_APP_HOST') { IPSocket.getaddress(Socket.gethostname) }}:#{Capybara.server_port}"
end

Capybara.javascript_driver = :firefox_headless
