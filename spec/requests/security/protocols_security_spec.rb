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

RSpec.describe 'ProtocolsController security', type: :request do
  include Devise::Test::IntegrationHelpers

  let(:catalog_referer) { { 'HTTP_REFERER' => 'http://www.example.com/service_request/catalog' } }

  let!(:protocol) do
    Study.new(
      short_title: 'Confidential Study Title',
      default_billing_type: 'r',
      show_additional_funding_sources: false,
      last_epic_push_status: 'complete'
    ).tap { |p| p.save(validate: false) }
  end

  let!(:unauthorized_user) do
    create(:identity, catalog_overlord: false, approved: true)
  end

  let!(:attacker_sr) do
    ServiceRequest.new(status: 'first_draft').tap { |sr| sr.save(validate: false) }
  end

  describe 'unauthenticated access and Referer-spoofing bypass' do
    it 'blocks unauthenticated scraping of GET /protocols/:id.js even with a spoofed catalog Referer' do
      get "/protocols/#{protocol.id}.js", headers: catalog_referer

      expect(response).to have_http_status(:unauthorized)
      expect(response.body).not_to include('Confidential Study Title')
    end

    it 'blocks unauthenticated access to all previously unprotected JS/JSON actions' do
      get "/protocols/#{protocol.id}/edit_billing.js", headers: catalog_referer
      expect(response).to have_http_status(:unauthorized)

      patch "/protocols/#{protocol.id}/update_billing.js",
            params: { protocol: { default_billing_type: 't' } },
            headers: catalog_referer
      expect(response).to have_http_status(:unauthorized)
      expect(protocol.reload.default_billing_type).to eq('r')

      patch "/protocols/#{protocol.id}/update_additional_funding_sources.js",
            params: { show_additional_funding_sources: true },
            headers: catalog_referer
      expect(response).to have_http_status(:unauthorized)
      expect(protocol.reload.show_additional_funding_sources).to be(false)

      get "/protocols/#{protocol.id}/push_to_epic_status.json", headers: catalog_referer
      expect(response).to have_http_status(:unauthorized)

      get '/protocols/validate_rmid.js',
          params: { protocol_id: protocol.id, protocol: { research_master_id: '12345' } },
          headers: catalog_referer
      expect(response).to have_http_status(:unauthorized)

      get '/protocol/get_study_type_note.js',
          params: { answers: { '0' => 'true' } },
          headers: catalog_referer
      expect(response).to have_http_status(:unauthorized)
    end

    it 'redirects unauthenticated HTML requests for Epic actions to sign in' do
      get "/protocols/#{protocol.id}/approve_epic_rights"
      expect(response).to redirect_to(new_identity_session_path)

      get "/protocols/#{protocol.id}/push_to_epic"
      expect(response).to redirect_to(new_identity_session_path)
    end
  end

  describe 'authenticated cross-protocol IDOR protection (zero-role user)' do
    before { sign_in unauthorized_user }

    it 'blocks viewing another team protocol via GET /protocols/:id.js' do
      get "/protocols/#{protocol.id}.js", params: { srid: attacker_sr.id }, headers: catalog_referer

      expect(response.body).not_to include('Confidential Study Title')
    end

    it 'blocks modifying billing on another team protocol' do
      patch "/protocols/#{protocol.id}/update_billing.js",
            params: { protocol: { default_billing_type: 't' } }

      expect(protocol.reload.default_billing_type).to eq('r')
    end

    it 'blocks toggling additional funding sources on another team protocol' do
      patch "/protocols/#{protocol.id}/update_additional_funding_sources.js",
            params: { show_additional_funding_sources: true }

      expect(protocol.reload.show_additional_funding_sources).to be(false)
    end

    it 'blocks reading Epic push status for another team protocol' do
      get "/protocols/#{protocol.id}/push_to_epic_status.json"

      expect(response.body).not_to include('last_epic_push_status')
    end

    it 'blocks triggering approve_epic_rights on another team protocol' do
      expect_any_instance_of(Protocol).not_to receive(:awaiting_final_review_for_epic_push)

      get "/protocols/#{protocol.id}/approve_epic_rights"
    end

    it 'blocks triggering push_to_epic on another team protocol' do
      expect_any_instance_of(ProtocolsController).not_to receive(:push_protocol_to_epic)

      get "/protocols/#{protocol.id}/push_to_epic"
    end

    it 'blocks probing another team protocol via validate_rmid' do
      expect(Protocol).not_to receive(:get_rmid)

      get '/protocols/validate_rmid.js',
          params: { protocol_id: protocol.id, protocol: { research_master_id: '12345' } },
          xhr: true
    end

    it 'rejects arbitrary class names in ProtocolsController#new type param' do
      allow_any_instance_of(Identity).to receive(:can_edit_service_request?).and_return(true)

      get '/protocols/new', params: { type: 'Identity', srid: attacker_sr.id }

      expect(response).to have_http_status(:bad_request),
        "Expected 400 Bad Request, got #{response.status} (redirected to: #{response.location})"
    end
  end

  describe 'public guest catalog allowlist regression check' do
    it 'still permits unauthenticated catalog service search from the catalog page' do
      get '/search/services.json', params: { term: 'test', srid: '' }, headers: catalog_referer

      expect(response).not_to have_http_status(:unauthorized)
    end
  end
end