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

module ProtocolsControllerShared
  extend ActiveSupport::Concern

  included do
   before_action -> { @action_name = action_name }, only: [:new, :edit]
  end

  ALLOWED_PROTOCOL_TYPES = { 'study' => Study, 'project' => Project }.freeze

  def new
    respond_to :html

    protocol_class = ALLOWED_PROTOCOL_TYPES[params[:type].to_s.downcase]
    return head(:bad_request) unless protocol_class

    @protocol = protocol_class.new
    @protocol.populate_for_edit
  end

  def update_additional_funding_sources
    respond_to :js
    @protocol = Protocol.find(params[:id])
    if @protocol.update(show_additional_funding_sources: params[:show_additional_funding_sources])
      head :ok
    else
      head :bad_request
    end
  end

  protected

  def sync_rmid_titles
    if @protocol.research_master_id.present?
      rmid_record = Protocol.get_rmid(@protocol.research_master_id)
      if rmid_record.present? && rmid_record['status'] != 404
        rmid_title = rmid_record['long_title']
        rmid_short_title = rmid_record['short_title']

        if @protocol.title != rmid_title || @protocol.short_title != rmid_short_title
          @protocol.update_columns(
            title: Protocol.new(title: rmid_title).title,
            short_title: Protocol.new(short_title: rmid_short_title).short_title
          )
        end
      end
    end
  end

  def find_protocol
    @protocol = Protocol.find(params[:id])
  end

  def protocol_params
    # Fix identity_id nil problem when lazy loading is enabled
    # when lazy loading is enabled, the identity may not exist in database yet, so we create it using lazy_identity_id if necessary here
    if Setting.get_value("use_ldap") && Setting.get_value("lazy_load_ldap") && params[:lazy_identity_id].present?
      params[:protocol][:primary_pi_role_attributes][:identity_id] = Identity.find_or_create(params[:lazy_identity_id]).id
    end

    # Sanitize date formats
    params[:protocol][:start_date]                            = sanitize_date params[:protocol][:start_date]                            if params[:protocol][:start_date]
    params[:protocol][:end_date]                              = sanitize_date params[:protocol][:end_date]                              if params[:protocol][:end_date]
    params[:protocol][:initial_budget_sponsor_received_date]  = sanitize_date params[:protocol][:initial_budget_sponsor_received_date]  if params[:protocol][:initial_budget_sponsor_received_date]
    params[:protocol][:budget_agreed_upon_date]               = sanitize_date params[:protocol][:budget_agreed_upon_date]               if params[:protocol][:budget_agreed_upon_date]
    params[:protocol][:recruitment_start_date]                = sanitize_date params[:protocol][:recruitment_start_date]                if params[:protocol][:recruitment_start_date]
    params[:protocol][:recruitment_end_date]                  = sanitize_date params[:protocol][:recruitment_end_date]                  if params[:protocol][:recruitment_end_date]
    params[:protocol][:funding_start_date]                    = sanitize_date params[:protocol][:funding_start_date]                    if params[:protocol][:funding_start_date]

    # Sanitize phone formats
    params[:protocol][:guarantor_phone] = sanitize_phone params[:protocol][:guarantor_phone] if params[:protocol][:guarantor_phone]

    if params[:protocol][:vertebrate_animals_info_attributes]
      params[:protocol][:vertebrate_animals_info_attributes][:iacuc_approval_date]   = sanitize_date params[:protocol][:vertebrate_animals_info_attributes][:iacuc_approval_date]
      params[:protocol][:vertebrate_animals_info_attributes][:iacuc_expiration_date] = sanitize_date params[:protocol][:vertebrate_animals_info_attributes][:iacuc_expiration_date]
    end

    params.require(:protocol).permit(
      :show_additional_funding_sources,
      :default_billing_type,
      :archived,
      :arms_attributes,
      :billing_business_manager_static_email,
      :brief_description,
      :budget_agreed_upon_date,
      :end_date,
      :federal_grant_code_id,
      :federal_grant_serial_number,
      :federal_grant_title,
      :federal_non_phs_sponsor,
      :federal_phs_sponsor,
      :funding_rfa,
      :funding_source,
      :funding_source_other,
      :funding_start_date,
      :funding_status,
      :guarantor_contact,
      :guarantor_email,
      :guarantor_phone,
      :identity_id,
      :indirect_cost_rate,
      :initial_amount,
      :initial_amount_clinical_services,
      :initial_budget_sponsor_received_date,
      :last_epic_push_status,
      :last_epic_push_time,
      :negotiated_amount,
      :negotiated_amount_clinical_services,
      :next_ssr_id,
      :recruitment_end_date,
      :recruitment_start_date,
      :requester_id,
      :research_master_id,
      :selected_for_epic,
      :short_title,
      :sponsor_name,
      :start_date,
      :study_type_question_group_id,
      :title,
      :type,
      :udak_project_number,
      additional_funding_sources_attributes: [:id, :funding_source, :funding_source_other, :sponsor_name, :comments, :federal_grant_code, :federal_grant_serial_number, :federal_grant_title, :phs_sponsor, :non_phs_sponsor, :_destroy],
      affiliations_attributes: [:id, :name, :new, :position, :_destroy],
      external_organizations_attributes: [:id, :collaborating_org_name, :collaborating_org_type, :comments, :collaborating_org_name_other, :collaborating_org_type_other, :_destroy],
      human_subjects_info_attributes: [
        :id,
        :nct_number,
        irb_records_attributes: [:id, :rmid_id, :pro_number, :irb_of_record, :submission_type, :approval_pending, :initial_irb_approval_date, :irb_approval_date, :irb_expiration_date, :_destroy, study_phase_ids: []]
      ],
      impact_areas_attributes: [:id, :name, :other_text, :new, :_destroy],
      investigational_products_info_attributes: [:id, :protocol_id, :ind_number, :inv_device_number, :exemption_type, :ind_on_hold],
      ip_patents_info_attributes: [:id, :patent_number, :inventors],
      primary_pi_role_attributes: [:id, :identity_id, :_destroy],
      research_types_info_attributes: [:id, :human_subjects, :vertebrate_animals, :investigational_products, :ip_patents],
      study_phase_ids: [],
      study_types_attributes: [:id, :name, :new, :position, :_destroy],
      study_type_answers_attributes: [:id, :answer, :study_type_question_id, :_destroy],
      vertebrate_animals_info_attributes: [:id, :iacuc_number, :name_of_iacuc, :iacuc_approval_date, :iacuc_expiration_date]
    )
  end
end
