class CreateVerificationRuns < ActiveRecord::Migration[8.0]
  def change
    create_table :verification_runs do |t|
      t.references :lead, null: false, foreign_key: true
      t.string :status, null: false, default: "queued"
      t.string :verdict
      t.integer :score
      t.jsonb :reasons, null: false, default: []
      t.integer :credits_charged, null: false, default: 0
      t.datetime :started_at
      t.datetime :completed_at

      t.timestamps
    end

    add_index :verification_runs, :verdict
  end
end
