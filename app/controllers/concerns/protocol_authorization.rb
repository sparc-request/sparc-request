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

module ProtocolAuthorization
  extend ActiveSupport::Concern

  private

  def find_admin_for_protocol
    if current_user.super_users.exists?(access_empty_protocols: true) && @protocol.sub_service_requests.empty?
      @admin = true
    else
      @admin = Protocol.for_admin(current_user.id).include?(@protocol)
    end
  end

  def protocol_authorizer_view
    @authorization      = ProtocolAuthorizer.new(@protocol, current_user)
    @permission_to_view = @permission_to_view.nil? ? @authorization.can_view? : @permission_to_view
    @permission_to_edit = @permission_to_edit.nil? ? @authorization.can_edit? : @permission_to_edit

    unless @permission_to_view || @admin
      authorization_error(
        t('error_pages.authorization_error.protocol_access_denied'),
        contact_key: :protocol_error_contact
      )
    end
  end

  def protocol_authorizer_edit
    @authorization      = ProtocolAuthorizer.new(@protocol, current_user)
    @permission_to_view = @permission_to_view.nil? ? @authorization.can_view? : @permission_to_view
    @permission_to_edit = @permission_to_edit.nil? ? @authorization.can_edit? : @permission_to_edit

    unless @permission_to_edit || @admin
      authorization_error(
        t('error_pages.authorization_error.protocol_edit_denied'),
        contact_key: :protocol_error_contact
      )
    end
  end

  def authorize_epic_action
    @authorization      = ProtocolAuthorizer.new(@protocol, current_user)
    @permission_to_edit = @permission_to_edit.nil? ? @authorization.can_edit? : @permission_to_edit

    unless @permission_to_edit || @admin || current_user.catalog_overlord?
      authorization_error(
        t('error_pages.authorization_error.epic_action_denied'),
        contact_key: :error_contact
      )
    end
  end
end