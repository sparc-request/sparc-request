class AddEpicAuthSetting < ActiveRecord::Migration[7.0]
  def change
    Setting.create(key: "epic_authentication", data_type: "boolean", value: 'false', friendly_name: "EPIC Call Authentication", description: "If this is set to true, .env variables for EPIC_AUTH_USERNAME and EPIC_AUTH_PASSWORD should exist.  All calls to the EPIC interface will be authenticated.", group: 'epic_settings', parent_key: 'use_epic', parent_value: 'true')
  end
end
