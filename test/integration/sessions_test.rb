require "test_helper"

class SessionsTest < ActionDispatch::IntegrationTest
  test "signing in creates a session and signing out ends it" do
    sign_in_as users(:acme_member)

    assert_redirected_to root_url
    assert_equal 1, users(:acme_member).sessions.count

    delete session_path

    assert_redirected_to new_session_path
    assert_equal 0, users(:acme_member).sessions.count
  end

  test "idle sessions expire and require signing in again" do
    sign_in_as users(:acme_member)
    Session.last.update_columns(updated_at: (Session::IDLE_TIMEOUT + 1.minute).ago)

    get leads_path

    assert_redirected_to new_session_path
    assert_equal 0, users(:acme_member).sessions.count
  end

  test "signing in clears the user's stale sessions" do
    stale = users(:acme_member).sessions.create!(created_at: (Session::LIFETIME + 1.day).ago, updated_at: 1.minute.ago)

    sign_in_as users(:acme_member)

    assert_not Session.exists?(stale.id)
  end
end
