class CreateCertificates < ActiveRecord::Migration[8.0]
  def change
    create_table :certificates do |t|
      t.references :account, null: false, foreign_key: true
      t.references :lead, null: false, foreign_key: true
      t.references :verification_run, null: false, foreign_key: true, index: { unique: true }
      t.string :public_id, null: false
      t.jsonb :payload, null: false
      t.string :digest, null: false
      t.string :signature, null: false
      t.string :previous_digest
      t.datetime :issued_at, null: false

      t.timestamps
    end

    add_index :certificates, :public_id, unique: true
    add_index :certificates, :digest, unique: true
  end
end
