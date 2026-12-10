require "test_helper"

class Layers::DuplicateDetectionTest < ActiveSupport::TestCase
  def lead_for(account, email:, phone:)
    Lead.new(account: account, pixel: account.pixels.first, email: email, phone: phone, captured_at: Time.current)
  end

  test "same phone and email in the account's CRM is an exact duplicate" do
    result = Layers::DuplicateDetection.call(lead_for(accounts(:acme), email: "alice@example.com", phone: "+13105550101"))

    assert_equal [:exact_duplicate], result.findings
    assert_equal "AC-1", result.details["crm_id"]
  end

  test "same phone with a different email is only a possible duplicate" do
    result = Layers::DuplicateDetection.call(lead_for(accounts(:acme), email: "alice.new@example.com", phone: "+13105550101"))

    assert_equal [:possible_duplicate], result.findings
    assert_equal ["phone"], result.details["matched_on"]
  end

  test "never matches against another account's CRM" do
    result = Layers::DuplicateDetection.call(lead_for(accounts(:acme), email: "bob@example.com", phone: "+13105550909"))

    assert_empty result.findings
  end
end
