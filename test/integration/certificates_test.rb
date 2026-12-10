require "test_helper"

class CertificatesTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @lead = leads(:acme_lead)
    @lead.pixel.update!(enabled_modules: %w[duplicate_detection])
    Verification.launch(@lead)
    perform_enqueued_jobs
    @certificate = @lead.certificates.sole
  end

  test "the owning account can view and download the certificate" do
    sign_in_as users(:acme_member)

    get certificate_path(@certificate)
    assert_response :success

    get certificate_path(@certificate, format: :json)
    assert_equal @certificate.digest, response.parsed_body["digest"]
  end

  test "another account cannot open the certificate" do
    sign_in_as users(:globex_admin)
    get certificate_path(@certificate)

    assert_response :not_found
  end

  test "anyone can check validity without seeing personal data" do
    get certificate_verification_path(@certificate, format: :json)

    assert_response :success
    assert response.parsed_body["valid"]
    assert_not_includes response.body, @lead.email
    assert_not_includes response.body, @lead.phone
  end

  test "a buyer's copy is matched against the registry" do
    document = @certificate.document

    post certificate_verifications_path, params: document.to_json, headers: { "Content-Type" => "application/json" }
    assert response.parsed_body["document_matches_registry"]

    document["payload"]["verification"]["verdict"] = "accept"
    post certificate_verifications_path, params: document.to_json, headers: { "Content-Type" => "application/json" }
    assert_not response.parsed_body["document_matches_registry"]
  end

  test "a body that is not a certificate document is a bad request" do
    ["[]", "\"cert_x\"", "{not json"].each do |body|
      post certificate_verifications_path, params: body, headers: { "Content-Type" => "application/json" }
      assert_response :bad_request
    end
  end
end
