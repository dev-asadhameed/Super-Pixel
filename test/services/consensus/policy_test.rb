require "test_helper"

class Consensus::PolicyTest < ActiveSupport::TestCase
  test "uses platform defaults when an account has no overrides" do
    policy = accounts(:acme).consensus_policy

    assert_equal 30, policy.review_at
    assert_equal :hard_stop, policy.rule_for(:litigator)
    assert_equal 30, policy.rule_for(:suspected_litigator)
  end

  test "account overrides replace only the rules they name" do
    accounts(:acme).update!(consensus_overrides: { "review_at" => 20, "findings" => { "suspected_litigator" => "hard_stop" } })
    policy = accounts(:acme).consensus_policy

    assert_equal 20, policy.review_at
    assert_equal 60, policy.reject_at
    assert_equal :hard_stop, policy.rule_for(:suspected_litigator)
    assert_equal 25, policy.rule_for(:vpn)
  end

  test "one account's overrides never change another account's policy" do
    accounts(:acme).update!(consensus_overrides: { "findings" => { "vpn" => "hard_stop" } })

    assert_equal 25, accounts(:globex).consensus_policy.rule_for(:vpn)
  end

  test "rejects invalid overrides" do
    account = accounts(:acme)

    account.consensus_overrides = { "findings" => { "made_up" => 10 } }
    assert_not account.valid?

    account.consensus_overrides = { "findings" => { "vpn" => 500 } }
    assert_not account.valid?

    account.consensus_overrides = { "review_at" => 70 }
    assert_not account.valid?

    account.consensus_overrides = { "on_layer_error" => "panic" }
    assert_not account.valid?
  end
end
