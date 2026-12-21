require 'rails_helper'

RSpec.describe 'User changes the funding status of a Protocol', js: true do
  let_there_be_lane
  fake_login_for_each_test
  build_study_type_question_groups
  build_study_type_questions

  def visit_edit_page
    visit dashboard_protocol_path(@protocol)
    wait_for_javascript_to_finish
    click_link I18n.t('protocols.edit', protocol_type: @protocol.model_name.human)
    wait_for_javascript_to_finish
  end

  def selected_funding_source
    find('#protocol_funding_source', visible: false).value
  end

  context 'from Pending Funding to Funded' do
    before :each do
      @protocol = create(:study_federally_funded, primary_pi: jug2, funding_status: 'pending_funding')
      visit_edit_page
    end

    it 'should keep the selected funding source' do
      expect(selected_funding_source).to eq('federal')

      bootstrap_select '#protocol_funding_status', 'Funded'

      expect(selected_funding_source).to eq('federal')
    end
  end

  context 'from Funded to Pending Funding and back' do
    before :each do
      @protocol = create(:study_federally_funded, primary_pi: jug2)
      visit_edit_page
    end

    it 'should keep the funding source chosen while pending' do
      bootstrap_select '#protocol_funding_status', 'Pending Funding'
      bootstrap_select '#protocol_funding_source', 'College Department'
      bootstrap_select '#protocol_funding_status', 'Funded'

      expect(selected_funding_source).to eq('college')
    end
  end
end
