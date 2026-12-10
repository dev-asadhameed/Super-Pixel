class CreateActivityEvents < ActiveRecord::Migration[8.0]
  def change
    create_table :activity_events do |t|
      t.references :account, null: false, foreign_key: true
      t.references :lead, foreign_key: true, index: false
      t.string :kind, null: false
      t.jsonb :data, null: false, default: {}

      t.timestamps
    end

    add_index :activity_events, [:lead_id, :id]
    add_index :activity_events, [:account_id, :created_at]
  end
end
