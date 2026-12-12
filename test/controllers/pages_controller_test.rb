require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  test "should get home" do
    get root_path

    assert_response :success
    assert_select ".home-hero"
    assert_select ".category-card", count: 6
    assert_select "a[href*='prompt=']", minimum: 6
    assert_select ".theme-switch[role='switch']"
    assert_select ".theme-switch[aria-label='Activar modo oscuro']"
  end

  test "should get credits" do
    get credits_path

    assert_response :success
    assert_select "h1", "Créditos"
    assert_select ".credit-card", count: 12
    assert_select "a", text: "Ver licencia de Font Awesome"
    assert_match(/Fraunces y DM Sans/, response.body)
    assert_match(/Fernando Garcia/, response.body)
    assert_match(/Cancún, Quintana Roo/, response.body)

    PagesController::PHOTO_CREDITS.each do |photo|
      assert_select "a[href=?]", photo[:photo_url]
      assert_select "a[href=?]", photo[:author_url]
    end
  end
end
