require "test_helper"

class DemosTest < ActionDispatch::IntegrationTest
  test "the demo index is only for signed in users and lists their own pixels" do
    get demos_path
    assert_redirected_to new_session_path

    sign_in_as users(:acme_member)
    get demos_path

    assert_response :success
    assert_select "code", text: pixels(:acme_main).public_id
    assert_select "code", text: pixels(:globex_main).public_id, count: 0
  end

  test "a landing page is public but hides the sample leads from guests" do
    Rails.application.load_seed

    get demo_path("px_3b7c22")

    assert_response :success
    assert_select "h2", text: "Try a scenario", count: 0

    sign_in_as users(:root)
    get demo_path("px_3b7c22")

    assert_select "h2", text: "Try a scenario"
  end
end
