class CreateVisits < ActiveRecord::Migration[8.0]
  def change
    create_table :visits do |t|
      t.references :pixel, null: false, foreign_key: true
      t.string :session_id, null: false
      t.string :ip_address
      t.string :user_agent
      t.string :page_url
      t.string :referrer
      t.datetime :started_at, null: false

      t.timestamps
    end

    add_index :visits, [:pixel_id, :session_id], unique: true
  end
end
