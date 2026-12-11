class CreditLedgerEntry < ApplicationRecord
  belongs_to :account
  belongs_to :verification_run, optional: true

  enum :kind, { allowance: "allowance", reservation: "reservation", refund: "refund" }

  validates :amount, numericality: { other_than: 0 }
  validates :balance_after, numericality: { greater_than_or_equal_to: 0 }
end
