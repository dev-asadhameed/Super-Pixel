class ActivityEvent < ApplicationRecord
  TERMINAL_KINDS = %w[final_verdict run_halted].freeze

  belongs_to :account
  belongs_to :lead, optional: true

  validates :kind, presence: true

  def self.log(kind, account:, lead: nil, **data)
    create!(kind: kind, account: account, lead: lead, data: data)
  end

  def terminal?
    TERMINAL_KINDS.include?(kind)
  end
end
