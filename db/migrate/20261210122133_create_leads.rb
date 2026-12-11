class CreateLeads < ActiveRecord::Migration[8.0]
  def change
    create_table :leads do |t|
      t.references :account, null: false, foreign_key: true
      t.references :pixel, null: false, foreign_key: true
      t.string :public_id, null: false
      t.string :session_id
      t.string :first_name
      t.string :last_name
      t.string :email, null: false
      t.string :phone, null: false
      t.string :ip_address
      t.string :user_agent
      t.string :landing_page_url
      t.string :campaign
      t.string :trusted_form_cert_url
      t.integer :form_dwell_ms
      t.datetime :captured_at, null: false

      t.timestamps
    end

    add_index :leads, :public_id, unique: true
    add_index :leads, [:account_id, :phone]
    add_index :leads, [:account_id, :email]
    add_index :leads, [:account_id, :captured_at]
  end
end
