# Copyright © 2011-2022 MUSC Foundation for Research Development
# All rights reserved.

# Redistribution and use in source and binary forms, with or without modification, are permitted provided that the following conditions are met:

# 1. Redistributions of source code must retain the above copyright notice, this list of conditions and the following disclaimer.

# 2. Redistributions in binary form must reproduce the above copyright notice, this list of conditions and the following
# disclaimer in the documentation and/or other materials provided with the distribution.

# 3. Neither the name of the copyright holder nor the names of its contributors may be used to endorse or promote products
# derived from this software without specific prior written permission.

# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING,
# BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT
# SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
# DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
# INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR
# TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

require 'rails_helper'

RSpec.describe 'User activates a survey', js: true do
  let_there_be_lane
  fake_login_for_each_test

  stub_config("site_admins", ["jug2"])

  context 'surveys' do
    before :each do
      allow_any_instance_of(Identity).to receive(:is_site_admin?).and_return(true)
      @survey = create(:system_survey)
      section = create(:section, survey: @survey)
      create(:question, question_type: 'dropdown', section: section)

      visit surveyor_surveys_path
      wait_for_javascript_to_finish

      bootstrap_dropdown("#surveyActions#{@survey.id}", /Activate/)
      wait_for_javascript_to_finish
    end

    scenario 'and sees the activated survey' do
      expect(@survey.reload.active).to eq(true)
      expect(page).to have_selector('.fa-check')
    end

    context 'and changes their mind and clicks disable' do
      before :each do
        # Activating refreshes the table via a rails-ujs request, which
        # wait_for_javascript_to_finish can't see, so wait for the new row.
        expect(page).to have_selector("#surveyActions#{@survey.id} + .dropdown-menu .dropdown-item", text: /Disable/, visible: :all)
        bootstrap_dropdown("#surveyActions#{@survey.id}", /Disable/)
        wait_for_javascript_to_finish
      end

      scenario 'and sees the disabled survey' do
        expect(@survey.reload.active).to eq(false)
        expect(page).to have_selector('.fa-times')
      end
    end
  end

  context 'forms' do
    before :each do
      org = create(:institution)
      create(:super_user, organization: org, identity: jug2)
      @form = create(:form, surveyable: org)
      section = create(:section, survey: @form)
      create(:question, question_type: 'dropdown', section: section)

      visit surveyor_surveys_path
      wait_for_javascript_to_finish

      bootstrap_dropdown("#surveyActions#{@form.id}", /Activate/)
      wait_for_javascript_to_finish
    end

    scenario 'and sees the activated form' do
      expect(@form.reload.active).to eq(true)
      expect(page).to have_selector('.fa-check')
    end

    context 'and changes their mind and clicks disable' do
      before :each do
        # Activating refreshes the table via a rails-ujs request, which
        # wait_for_javascript_to_finish can't see, so wait for the new row.
        expect(page).to have_selector("#surveyActions#{@form.id} + .dropdown-menu .dropdown-item", text: /Disable/, visible: :all)
        bootstrap_dropdown("#surveyActions#{@form.id}", /Disable/)
        wait_for_javascript_to_finish
      end

      scenario 'and sees the disabled form' do
        expect(@form.reload.active).to eq(false)
        expect(page).to have_selector('.fa-times')
      end
    end
  end
end
