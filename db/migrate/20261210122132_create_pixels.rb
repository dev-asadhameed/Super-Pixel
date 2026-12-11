class CreatePixels < ActiveRecord::Migration[8.0]
  def change
    create_table :pixels do |t|
      t.references :account, null: false, foreign_key: true
      t.string :public_id, null: false
      t.string :name, null: false
      t.string :allowed_domains, array: true, null: false, default: []
      t.string :enabled_modules, array: true, null: false, default: []
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :pixels, :public_id, unique: true
  end
end
