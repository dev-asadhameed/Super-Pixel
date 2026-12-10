require "test_helper"

class TenantIsolationTest < ActionDispatch::IntegrationTest
  test "guests are sent to sign in" do
    get leads_path

    assert_redirected_to new_session_path
  end

  test "member only sees leads from their own account" do
    sign_in_as users(:acme_member)
    get leads_path

    assert_response :success
    assert_select "td", text: leads(:acme_lead).public_id
    assert_select "td", text: leads(:globex_lead).public_id, count: 0
  end

  test "member cannot open another account's lead by id" do
    sign_in_as users(:acme_member)
    get lead_path(leads(:globex_lead))

    assert_response :not_found
  end

  test "account admin cannot open another account's lead by id" do
    sign_in_as users(:globex_admin)
    get lead_path(leads(:acme_lead))

    assert_response :not_found
  end

  test "account users cannot reach the admin area" do
    [users(:acme_member), users(:acme_admin)].each do |user|
      sign_in_as user
      get admin_accounts_path

      assert_response :forbidden
    end
  end

  test "super admin lands on the admin area and sees every account" do
    sign_in_as users(:root)
    get root_path

    assert_redirected_to admin_accounts_path

    follow_redirect!
    assert_select "td", text: accounts(:acme).name
    assert_select "td", text: accounts(:globex).name
  end

  test "super admin dashboard flags an account that is about to run dry" do
    accounts(:globex).update!(status: :past_due, credits_remaining: 20, avg_daily_burn: 400)
    sign_in_as users(:root)
    get admin_accounts_path

    assert_select "tr.health-critical td a", text: accounts(:globex).name
    assert_select "tr.health-critical td", text: /Past due/

    get admin_account_path(accounts(:globex))
    assert_response :success
  end

  test "super admin cannot use tenant routes" do
    sign_in_as users(:root)
    get leads_path

    assert_response :forbidden
  end
end
