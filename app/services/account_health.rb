class AccountHealth
  LEVELS = %w[critical warning ok].freeze
  WINDOW = 7.days

  attr_reader :account

  delegate :name, :plan, :status, :credits_remaining, :monthly_credit_allowance, to: :account

  def initialize(account)
    @account = account
  end

  def credits_used
    [monthly_credit_allowance - credits_remaining, 0].max
  end

  def usage_percent
    return 0 if monthly_credit_allowance.zero?

    (credits_used * 100.0 / monthly_credit_allowance).round
  end

  def observed_daily_burn
    consumed = -account.credit_ledger_entries.where(kind: %w[reservation refund], created_at: WINDOW.ago..).sum(:amount)
    (consumed / WINDOW.in_days).round
  end

  def daily_burn
    [account.avg_daily_burn, observed_daily_burn].max
  end

  def days_left
    return if daily_burn.zero?

    (credits_remaining.to_f / daily_burn).round(1)
  end

  def run_cost
    Credits.cost_of(account.enabled_modules)
  end

  def halted_runs
    account.verification_runs.halted.where(created_at: WINDOW.ago..).count
  end

  def alerts
    alerts = []
    alerts << "Suspended" if account.suspended?
    alerts << "Past due" if account.past_due?
    alerts << "Cannot afford a full check (#{run_cost} credits)" if credits_remaining < run_cost
    alerts << "Runs dry in #{days_left} days" if days_left && days_left < Credits.config[:warning_days]
    alerts << "#{halted_runs} checks halted for credits this week" if halted_runs.positive?
    alerts
  end

  def level
    if account.suspended? || credits_remaining < run_cost || (days_left && days_left < Credits.config[:critical_days])
      "critical"
    elsif alerts.any?
      "warning"
    else
      "ok"
    end
  end

  def severity
    LEVELS.index(level)
  end
end
