require "test_helper"

class AccountHealthTest < ActiveSupport::TestCase
  setup do
    @account = accounts(:acme)
    @account.update!(monthly_credit_allowance: 1000, credits_remaining: 500, avg_daily_burn: 50, enabled_modules: %w[anura dnc])
  end

  def health
    AccountHealth.new(@account.reload)
  end

  test "a funded account is healthy" do
    assert_equal "ok", health.level
    assert_equal 10.0, health.days_left
    assert_equal 50, health.usage_percent
  end

  test "observed ledger usage raises the burn rate above the baseline" do
    @account.credit_ledger_entries.create!(kind: :reservation, amount: -1400, balance_after: 0, created_at: 2.days.ago)
    @account.credit_ledger_entries.create!(kind: :refund, amount: 14, balance_after: 14, created_at: 1.day.ago)

    assert_equal 198, health.daily_burn
    assert_equal "warning", health.level
  end

  test "less than a day of credit is critical" do
    @account.update!(credits_remaining: 30)

    assert_equal "critical", health.level
    assert_includes health.alerts.join, "Runs dry in 0.6 days"
  end

  test "an account that cannot afford one full check is critical" do
    @account.update!(credits_remaining: 2, avg_daily_burn: 0)

    assert_equal "critical", health.level
    assert_includes health.alerts.join, "Cannot afford a full check (3 credits)"
  end

  test "past due is flagged even with credit left" do
    @account.update!(status: :past_due)

    assert_equal "warning", health.level
    assert_includes health.alerts, "Past due"
  end
end
