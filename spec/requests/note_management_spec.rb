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

RSpec.describe "Note Management", type: :request do
  include Devise::Test::IntegrationHelpers

  let!(:current_user)     { create(:identity, approved: true) }
  let!(:protocol)         { create(:study_federally_funded, primary_pi: current_user) }
  let!(:service_request)  { create(:service_request_without_validations, protocol: protocol) }
  let!(:line_item)        { create(:line_item_without_validations, service_request: service_request, service: create(:service)) }

  before :each do
    sign_in current_user
  end

  def note_params(note = { notable_id: line_item.id, notable_type: LineItem.name })
    { note: note, srid: service_request.id, format: :js }
  end

  it 'should display the notes for the notable' do
    note = create(:note, notable: line_item, identity: current_user, body: 'test')

    get notes_url, params: note_params, xhr: true

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("id=\\'note#{note.id}\\'")
  end

  it 'should create a note' do
    expect{
      post notes_url, params: note_params({ identity_id: current_user.id, notable_id: line_item.id, notable_type: LineItem.name, body: "test" }), xhr: true
      expect(response).to have_http_status(:ok)

      expect(response.body).to include("id=\\'note#{Note.last.id}\\'")
    }.to change(Note, :count).by(1)
  end

  it 'should update a note' do
    note = create(:note, notable: line_item, identity: current_user, body: 'test')

    expect{
      get edit_note_url(note), params: note_params({ notable_id: note.notable_id, notable_type: note.notable_type }), xhr: true
      expect(response).to have_http_status(:ok)

      put note_url(note), params: note_params({ notable_id: note.notable_id, notable_type: note.notable_type, body: 'duly noted' }), xhr: true
      expect(response).to have_http_status(:ok)

      expect(response.body).to include('duly noted')
      note.reload
    }.to change(note, :body).to('duly noted')
  end

  it 'should destroy a note' do
    note = create(:note, notable: line_item, identity: current_user)

    expect{
      delete note_url(note), params: note_params({ notable_id: note.notable_id, notable_type: note.notable_type }), xhr: true
      expect(response).to have_http_status(:ok)
    }.to change(Note, :count).by(-1)
  end
end
