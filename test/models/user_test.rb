require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "super admin cannot belong to an account" do
    user = users(:root)
    user.account = accounts(:acme)

    assert_not user.valid?
  end

  test "account users must belong to an account" do
    user = users(:acme_member)
    user.account = nil

    assert_not user.valid?
  end
end
