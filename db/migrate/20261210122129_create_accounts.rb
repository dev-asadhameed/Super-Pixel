class CreateAccounts < ActiveRecord::Migration[8.0]
  def change
    create_table :accounts do |t|
      t.string :slug, null: false
      t.string :name, null: false
      t.string :plan, null: false
      t.string :status, null: false, default: "active"
      t.integer :monthly_credit_allowance, null: false, default: 0
      t.integer :credits_remaining, null: false, default: 0
      t.integer :avg_daily_burn, null: false, default: 0
      t.date :cycle_start
      t.date :cycle_end
      t.string :enabled_modules, array: true, null: false, default: []
      t.string :billing_contact

      t.timestamps
    end

    add_index :accounts, :slug, unique: true
  end
end
