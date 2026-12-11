require "test_helper"

class LeadTest < ActiveSupport::TestCase
  test "takes its account from the pixel" do
    lead = Lead.create!(pixel: pixels(:acme_main), email: "new@example.com", phone: "+13105550303", captured_at: Time.current)

    assert_equal accounts(:acme), lead.account
  end

  test "cannot be written into another account through a foreign pixel" do
    lead = Lead.new(account: accounts(:acme), pixel: pixels(:globex_main), email: "x@example.com", phone: "+1", captured_at: Time.current)

    assert_not lead.valid?
    assert_includes lead.errors[:pixel], "belongs to a different account"
  end
end
