class CreateLayerResults < ActiveRecord::Migration[8.0]
  def change
    create_table :layer_results do |t|
      t.references :verification_run, null: false, foreign_key: true
      t.string :layer, null: false
      t.string :state, null: false, default: "pending"
      t.string :outcome
      t.integer :points, null: false, default: 0
      t.string :reason
      t.jsonb :details, null: false, default: {}
      t.integer :credits_charged, null: false, default: 0
      t.datetime :completed_at

      t.timestamps
    end

    add_index :layer_results, [:verification_run_id, :layer], unique: true
  end
end
