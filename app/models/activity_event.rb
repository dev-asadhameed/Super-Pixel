class ActivityEvent < ApplicationRecord
  KINDS = %w[visit_recorded lead_received run_started layer_result final_verdict run_halted].freeze
  TERMINAL_KINDS = %w[final_verdict run_halted].freeze

  belongs_to :account
  belongs_to :lead, optional: true

  validates :kind, inclusion: { in: KINDS }

  def self.log(kind, account:, lead: nil, **data)
    create!(kind: kind, account: account, lead: lead, data: data)
  end

  def terminal?
    TERMINAL_KINDS.include?(kind)
  end
end
