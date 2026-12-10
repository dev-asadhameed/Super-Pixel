require "test_helper"

class PixelsTest < ActionDispatch::IntegrationTest
  def pixel_params(**overrides)
    { pixel: { name: "Spring promo", allowed_domains: "promo.acme.example\nhttps://www.acme.example/landing", enabled_modules: ["", "anura", "dnc"], active: "1" }.merge(overrides) }
  end

  test "account admin creates a pixel for their own account and gets a snippet" do
    sign_in_as users(:acme_admin)

    assert_difference -> { accounts(:acme).pixels.count } do
      post pixels_path, params: pixel_params
    end

    pixel = accounts(:acme).pixels.order(:created_at).last
    assert_redirected_to pixel_path(pixel)
    assert_match(/\Apx_\h{6}\z/, pixel.public_id)
    assert_equal %w[promo.acme.example www.acme.example], pixel.allowed_domains
    assert_equal %w[anura dnc], pixel.enabled_modules

    follow_redirect!
    assert_select "textarea.snippet", text: /data-pixel-id="#{pixel.public_id}"/
  end

  test "a pixel cannot enable layers the account has not paid for" do
    sign_in_as users(:globex_admin)
    post pixels_path, params: pixel_params(enabled_modules: ["voice"])

    assert_response :unprocessable_entity
    assert_equal 1, accounts(:globex).pixels.count
  end

  test "members can view pixels but not create or edit them" do
    sign_in_as users(:acme_member)

    get pixel_path(pixels(:acme_main))
    assert_response :success

    post pixels_path, params: pixel_params
    assert_response :forbidden

    patch pixel_path(pixels(:acme_main)), params: { pixel: { name: "Hijacked" } }
    assert_response :forbidden
  end

  test "an admin cannot view or edit another account's pixel" do
    sign_in_as users(:acme_admin)

    get pixel_path(pixels(:globex_main))
    assert_response :not_found

    patch pixel_path(pixels(:globex_main)), params: { pixel: { name: "Hijacked" } }
    assert_response :not_found
    assert_equal "globex.example", pixels(:globex_main).reload.name
  end

  test "pixels are paged" do
    sign_in_as users(:acme_admin)
    55.times { |i| accounts(:acme).pixels.create!(name: "Pixel #{i}", allowed_domains: ["p#{i}.acme.example"], enabled_modules: ["anura"]) }

    get pixels_path
    assert_select "tbody tr", Page::SIZE
    assert_select "a", text: "Next →"

    get pixels_path(page: 2)
    assert_select "tbody tr", 6
    assert_select "a", text: "← Previous"
  end
end
