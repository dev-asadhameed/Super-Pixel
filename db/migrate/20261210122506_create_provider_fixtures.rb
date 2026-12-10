class CreateProviderFixtures < ActiveRecord::Migration[8.0]
  def change
    create_table :provider_fixtures do |t|
      t.string :provider, null: false
      t.string :lead_ref, null: false
      t.jsonb :payload, null: false, default: {}

      t.timestamps
    end

    add_index :provider_fixtures, [:provider, :lead_ref], unique: true
  end
end
