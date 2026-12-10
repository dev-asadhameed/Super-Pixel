class CreateCrmRecords < ActiveRecord::Migration[8.0]
  def change
    create_table :crm_records do |t|
      t.references :account, null: false, foreign_key: true
      t.string :external_id, null: false
      t.string :first_name
      t.string :last_name
      t.string :email
      t.string :phone
      t.datetime :crm_created_at

      t.timestamps
    end

    add_index :crm_records, [:account_id, :external_id], unique: true
    add_index :crm_records, [:account_id, :phone]
    add_index :crm_records, [:account_id, :email]
  end
end
