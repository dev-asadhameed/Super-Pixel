class AccountHealth
  include Comparable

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
    issues.map(&:last)
  end

  def level
    issues.map(&:first).min_by { |level| LEVELS.index(level) } || "ok"
  end

  def severity
    LEVELS.index(level)
  end

  def <=>(other)
    [severity, days_left || Float::INFINITY] <=> [other.severity, other.days_left || Float::INFINITY]
  end

  private

  def issues
    @issues ||= [
      (["critical", "Suspended"] if account.suspended?),
      (["warning", "Past due"] if account.past_due?),
      (["critical", "Cannot afford a full check (#{run_cost} credits)"] if credits_remaining < run_cost),
      ([days_left < Credits.config[:critical_days] ? "critical" : "warning", "Runs dry in #{days_left} days"] if days_left && days_left < Credits.config[:warning_days]),
      (["warning", "#{halted_runs} checks halted for credits this week"] if halted_runs.positive?)
    ].compact
  end
end
