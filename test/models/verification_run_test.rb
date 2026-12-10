require "test_helper"

class VerificationRunTest < ActiveJob::TestCase
  setup do
    @lead = leads(:acme_lead)
    @lead.update!(fixture_ref: "T-1")
    @account = @lead.account
    ProviderFixture.create!(provider: "anura", lead_ref: "T-1", payload: { "result" => "good" })
    ProviderFixture.create!(provider: "voice", lead_ref: "T-1", payload: { "has_sample" => false })
  end

  def enable(*layers)
    @account.update!(enabled_modules: layers)
    @lead.pixel.update!(enabled_modules: layers)
  end

  test "reserves the cost of every enabled layer before any check runs" do
    enable("anura", "dnc", "duplicate_detection")

    run = VerificationRun.launch(@lead)

    assert run.running?
    assert_equal 4, run.credits_charged
    assert_equal 496, @account.reload.credits_remaining
    assert_equal [-4], @account.credit_ledger_entries.reservation.pluck(:amount)
    assert_enqueued_jobs 3, only: LayerCheckJob
  end

  test "refunds layers that were not applicable or errored" do
    enable("anura", "voice", "dnc")

    run = VerificationRun.launch(@lead)
    perform_enqueued_jobs

    run.reload
    assert run.completed?
    assert_equal 2, run.credits_charged
    assert_equal 498, @account.reload.credits_remaining
    assert_equal [-8, 6], @account.credit_ledger_entries.order(:id).pluck(:amount)
    assert_equal({ "anura" => 2, "voice" => 0, "dnc" => 0 }, run.layer_results.where(layer: %w[anura voice dnc]).to_h { |r| [r.layer, r.credits_charged] })
  end

  test "halts before running anything when the account cannot cover the run" do
    enable("anura", "voice")
    @account.update!(credits_remaining: 6)

    run = VerificationRun.launch(@lead)

    assert run.halted?
    assert_match "Out of credits", run.reasons.first
    assert_empty run.layer_results
    assert_equal 6, @account.reload.credits_remaining
    assert_empty @account.credit_ledger_entries
    assert_no_enqueued_jobs
  end

  test "a suspended account cannot start a run" do
    enable("anura")
    @account.update!(status: :suspended)

    assert VerificationRun.launch(@lead).halted?
  end

  test "the ledger always explains the balance" do
    enable("anura", "voice", "dnc")
    starting = @account.credits_remaining

    2.times do |index|
      lead = Lead.create!(pixel: @lead.pixel, email: "n#{index}@example.com", phone: "+1310555030#{index}", captured_at: Time.current, fixture_ref: "T-1")
      VerificationRun.launch(lead)
    end
    perform_enqueued_jobs

    assert_equal starting + @account.credit_ledger_entries.sum(:amount), @account.reload.credits_remaining
  end
end
