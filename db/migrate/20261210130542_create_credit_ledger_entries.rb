class CreateCreditLedgerEntries < ActiveRecord::Migration[8.0]
  def change
    create_table :credit_ledger_entries do |t|
      t.references :account, null: false, foreign_key: true
      t.references :verification_run, foreign_key: true
      t.string :kind, null: false
      t.integer :amount, null: false
      t.integer :balance_after, null: false
      t.string :description

      t.timestamps
    end

    add_index :credit_ledger_entries, [:account_id, :created_at]
  end
end
