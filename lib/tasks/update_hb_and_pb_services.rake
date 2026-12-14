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

# This script works for both HB and PB services

desc "Update HB or PB pricing and service attributes"
task :update_hb_or_pb_services => :environment do

  def prompt(*args)
    print(*args)
    STDIN.gets.strip
  end

  def get_file(error=false)
    puts "No import file specified or the file specified does not exist in tmp" if error
    file = prompt "Please specify the file name to import from tmp (must be a CSV): "

    while file.blank? or not File.exist?(Rails.root.join("tmp", file))
      file = get_file(true)
    end

    file
  end

  def update_service_pricing(service, row)
    errors = nil

    pricing_map = service.pricing_maps.build( full_rate: Service.dollars_to_cents(row['Service Rate'].to_s),
                                              corporate_rate: Service.dollars_to_cents(row['Corporate Rate'].to_s),
                                              federal_rate: Service.dollars_to_cents(row['Federal Rate'].to_s),
                                              member_rate: Service.dollars_to_cents(row['Member Rate'].to_s),
                                              other_rate: Service.dollars_to_cents(row['Other Rate'].to_s),
                                              unit_factor: row['Unit Factor'],
                                              unit_type: row['Clinical Qty Type'],
                                              unit_minimum: row['Qty Min'],
                                              units_per_qty_max: service.current_effective_pricing_map.units_per_qty_max,
                                              quantity_type: service.current_effective_pricing_map.quantity_type,
                                              otf_unit_type: service.current_effective_pricing_map.otf_unit_type,
                                              quantity_minimum: service.current_effective_pricing_map.quantity_minimum,
                                              display_date: Date.strptime(row['Display Date'], "%m/%d/%Y"),
                                              effective_date: Date.strptime(row['Effective Date'], "%m/%d/%Y"),
                                              audit_comment: 'created by script'
                                              )
    if pricing_map.valid?
      pricing_map.save
    else
      errors = "#{pricing_map.errors.messages.map{ |k,v| "#{k}: #{v}"}.join(', ')}"
    end

    return errors
  end

  puts ""
  puts "Reading in file..."
  input_file = Rails.root.join("tmp", get_file)
  continue = prompt('Preparing to modify the services. Are you sure you want to continue? (y/n): ')

  if (continue == 'y') || (continue == 'Y')
    ActiveRecord::Base.transaction do

      CSV.open("tmp/updates.csv", "w") do |csv|
        csv << ['Service ID', 'Service Exists?', 'Old EAP ID', 'New EAP ID', 'EAP Differs?',
                'Old Charge Code', 'New Charge Code', 'Charge Code Differs?',
                'Old Revenue Code', 'New Revenue Code', 'Revenue Code Updated?',
                'Old CPT Code', 'New CPT Code', 'CPT Code Updated?',
                'Old Is Available', 'New Is Available', 'Is Available Updated?',
                'Old Service Name', 'New Service Name', 'Service Name Updated?',
                'Pricing Map Updated?', 'Pricing Map Errors',
                'Old Full Rate', 'New Full Rate',
                'Old Corporate Rate', 'New Corporate Rate',
                'Old Federal Rate', 'New Federal Rate',
                'Import Raw Data'
               ]
      end 

      CSV.foreach(input_file, headers: true, :encoding => 'windows-1251:utf-8') do |row|
        puts "Working on #{row['Service ID'].to_i}"
        service = Service.where(id: row['Service ID'].to_i).first
        updates = { service_id: row['Service ID'].to_i, service_exists: false,
                    eap_id_old: nil, eap_id_new: row['EAP ID'], eap_diff: false,
                    charge_code_old: nil, charge_code_new: row['Charge Code'], charge_code_diff: false,
                    revenue_code_old: nil, revenue_code_new: (row['Revenue Code'].present? ? row['Revenue Code'].rjust(4, '0') : nil), revenue_code_updated: false,
                    cpt_code_old: nil, cpt_code_new: row['CPT Code'], cpt_code_updated: false,
                    is_available_old: nil, is_available_new: (row['Is Available'] == 'Y' ? true : false), is_available_updated: false,
                    service_name_old: nil, service_name_new: row['Procedure Name'], service_name_updated: false,
                    pricing_map_updated: false, pricing_map_error: nil,
                    full_rate_old: nil, full_rate_new: row['Service Rate'],
                    corporate_rate_old: nil, corporate_rate_new: row['Corporate Rate'],
                    federal_rate_old: nil, federal_rate_new: row['Federal Rate'],
                    import_data: row.to_json
                  } 

        if service

          updates[:service_exists] = true
          updates[:eap_id_old] = service.eap_id
          updates[:charge_code_old] = service.charge_code
          updates[:revenue_code_old] = service.revenue_code
          updates[:cpt_code_old] = service.cpt_code
          updates[:is_available_old] = service.is_available
          updates[:service_name_old] = service.name
          updates[:full_rate_old] = Service.cents_to_dollars(service.current_effective_pricing_map.full_rate)
          updates[:corporate_rate_old] = Service.cents_to_dollars(service.current_effective_pricing_map.corporate_rate)
          updates[:federal_rate_old] = Service.cents_to_dollars(service.current_effective_pricing_map.federal_rate)

          # add to log if EAP ID or Charge Code changes
          if row['EAP ID'].present? && (service.eap_id != row['EAP ID'])
            updates[:eap_diff] = true
          end
          
          if row['Charge Code'].present? && (service.charge_code != row['Charge Code'])
            updates[:charge_code_diff] = true
          end

          if row['Revenue Code'].present? && (service.revenue_code != row['Revenue Code'].rjust(4, '0'))
            updates[:revenue_code_updated] = true
            service.revenue_code = row['Revenue Code'].rjust(4, '0')
          end

          if service.cpt_code != row['CPT Code']
            updates[:cpt_code_updated] = true
            service.cpt_code = row['CPT Code'] == 'NULL' ? nil : row['CPT Code']
          end

          row_is_available = (row['Is Available'] == 'Y' ? true : false)
          if service.is_available != row_is_available
            updates[:is_available_updated] = true
            service.is_available = row_is_available
          end

          if service.name != row['Procedure Name']
            updates[:service_name_updated] = true
            service.name = row['Procedure Name']
          end

          # update pricing map regardless of changes, we want a new map with the new date
            
          pricing_map_errors = update_service_pricing(service, row)

          if pricing_map_errors
            updates[:pricing_map_error] = pricing_map_errors
          else
            updates[:pricing_map_updated] = true
          end

          service.audit_comment = 'updated by script'
          service.save
        else
          updates[:service_exists] = false
        end

        # write to the updates file in real time
        CSV.open("tmp/updates.csv", "a") do |csv|
          csv << updates.values
        end 
      end
    end
  else
    puts 'Exiting rake task...'
  end
end
