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

class IdentitiesController < ApplicationController
  before_action :authenticate_identity!
  before_action :authorize_site_admin, only: [:approve_account, :disapprove_account]
  before_action :find_identity, except: [:save_column_preferences, :fetch_column_preferences]

  def approve_account
    respond_to :html

    if !@identity.try(:approved)
      @identity.update_attribute(:approved, true)
      Notifier.account_status_change(@identity, true).deliver unless @identity.email.blank?
      flash[:success] = t('devise.approvals.approved', login: @identity.email)
    else
      flash[:alert] = t('devise.approvals.already_approved')
    end

    redirect_to root_path
  end

  def disapprove_account
    respond_to :html

    if @identity.try(:approved) != false
      @identity.update_attribute(:approved, false)
      Notifier.account_status_change(@identity, false).deliver unless @identity.email.blank?
      flash[:success] = t('devise.approvals.disapproved', login: @identity.email)
    else
      flash[:alert] = t('devise.approvals.already_disapproved')
    end

    redirect_to root_path
  end

  def save_column_preferences
    cp = ColumnPreference.find_or_initialize_by identity: current_user, table_id: params[:table_id]
    cp.column_preferences = params[:column_preferences]

    respond_to do |format|
      if cp.save
        format.js { head :ok }
      else
        format.js { head :bad_request }
      end
    end
  end
  
  def fetch_column_preferences
    cp = ColumnPreference.find_or_initialize_by identity: current_user, table_id: params[:table_id]
    render json: cp.column_preferences
  end

  private

  def find_identity
    @identity = Identity.find(params[:id])
  end
end
