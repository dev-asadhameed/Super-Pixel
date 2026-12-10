require "test_helper"

class Layers::DuplicateDetectionTest < ActiveSupport::TestCase
  def lead_for(account, email:, phone:)
    Lead.new(account: account, pixel: account.pixels.first, email: email, phone: phone, captured_at: Time.current)
  end

  test "same phone and email in the account's CRM is an exact duplicate" do
    result = Layers::DuplicateDetection.call(lead_for(accounts(:acme), email: "alice@example.com", phone: "+13105550101"))

    assert_equal [:exact_duplicate], result.findings
    assert_equal "AC-1", result.details["matched_id"]
    assert_equal "crm", result.details["source"]
  end

  test "a lead this account already captured is an exact duplicate" do
    earlier = Lead.create!(pixel: pixels(:acme_main), email: "repeat@example.com", phone: "+13105550777", captured_at: 1.hour.ago)
    result = Layers::DuplicateDetection.call(lead_for(accounts(:acme), email: "repeat@example.com", phone: "+13105550777"))

    assert_equal [:exact_duplicate], result.findings
    assert_equal earlier.public_id, result.details["matched_id"]
    assert_equal "lead", result.details["source"]
    assert_equal 1.0, result.details["hours_apart"]
  end

  test "a lead does not match itself when re-verified" do
    lead = Lead.create!(pixel: pixels(:acme_main), email: "once@example.com", phone: "+13105550778", captured_at: Time.current)

    assert_empty Layers::DuplicateDetection.call(lead).findings
  end

  test "never matches another account's earlier leads" do
    Lead.create!(pixel: pixels(:globex_main), email: "theirs@example.com", phone: "+13105550779", captured_at: 1.hour.ago)
    result = Layers::DuplicateDetection.call(lead_for(accounts(:acme), email: "theirs@example.com", phone: "+13105550779"))

    assert_empty result.findings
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
