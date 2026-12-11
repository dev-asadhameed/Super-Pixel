require "test_helper"

class Consensus::EngineTest < ActiveSupport::TestCase
  POLICY = Consensus::Policy.new(
    review_at: 30,
    reject_at: 60,
    on_layer_error: "review",
    findings: {
      litigator: "hard_stop", dnc_listed: "hard_stop", vpn: 25, datacenter_ip: 15, ip_switch: 20,
      anura_suspect: 30, phone_disagreement: 25, email_undeliverable: 35, possible_duplicate: 20
    }
  )

  def result(layer, findings = [], state: :completed, details: {})
    Layers::Result.new(layer: layer.to_s, state: state, findings: findings, details: details)
  end

  def decide(*results, policy: POLICY)
    Consensus::Engine.call(results, policy: policy)
  end

  test "accepts when every layer passes" do
    decision = decide(result(:anura), result(:dnc))

    assert_equal :accept, decision.verdict
    assert_equal 0, decision.score
    assert_equal ["All enabled layers passed"], decision.reasons
  end

  test "a single hard stop rejects regardless of score" do
    decision = decide(result(:anura), result(:blacklist_alliance, [:litigator]))

    assert_equal :reject, decision.verdict
    assert_match "litigator", decision.reasons.first
  end

  test "a layer votes once with its strongest finding" do
    decision = decide(result(:vpn_proxy, [:vpn, :datacenter_ip, :ip_switch]))

    assert_equal 25, decision.score
    assert_equal :accept, decision.verdict
  end

  test "soft signals from different layers add up" do
    assert_equal :review, decide(result(:anura, [:anura_suspect])).verdict
    assert_equal :review, decide(result(:anura, [:anura_suspect]), result(:phone_validation, [:phone_disagreement])).verdict
    assert_equal :reject, decide(result(:anura, [:anura_suspect]), result(:email_validation, [:email_undeliverable])).verdict
  end

  test "a soft duplicate alone is accepted but still explained" do
    decision = decide(result(:duplicate_detection, [:possible_duplicate]))

    assert_equal :accept, decision.verdict
    assert_match "+20", decision.reasons.first
  end

  test "an errored layer sends a clean lead to review" do
    decision = decide(result(:anura), result(:dnc, state: :errored, details: { "error" => "timeout" }))

    assert_equal :review, decision.verdict
    assert_includes decision.reasons, "dnc unavailable"
  end

  test "an errored layer is ignored when the policy fails open" do
    policy = Consensus::Policy.new(review_at: 30, reject_at: 60, on_layer_error: "ignore", findings: {})

    assert_equal :accept, decide(result(:dnc, state: :errored), policy: policy).verdict
  end

  test "an errored layer never hides a hard stop" do
    assert_equal :reject, decide(result(:dnc, [:dnc_listed]), result(:anura, state: :errored)).verdict
  end

  test "not enabled and not applicable layers add nothing and stay distinct" do
    decision = decide(result(:vpn_proxy, state: :not_enabled), result(:voice, state: :not_applicable), result(:anura))
    states = decision.assessments.to_h { |assessment| [assessment.layer, assessment.state] }

    assert_equal :accept, decision.verdict
    assert_equal({ "vpn_proxy" => :not_enabled, "voice" => :not_applicable, "anura" => :completed }, states)
    assert_nil decision.assessments.first.outcome
  end

  test "hard stops are listed before weighted reasons" do
    decision = decide(result(:anura, [:anura_suspect]), result(:dnc, [:dnc_listed]))

    assert_match "Do-Not-Call", decision.reasons.first
  end
end
