require "test_helper"

class CertificateTest < ActiveJob::TestCase
  setup do
    @lead = leads(:acme_lead)
    @lead.update!(fixture_ref: "T-1", trusted_form_cert_url: "https://cert.trustedform.example/abc")
    @lead.account.update!(enabled_modules: %w[anura voice])
    @lead.pixel.update!(enabled_modules: %w[anura voice])
    ProviderFixture.create!(provider: "anura", lead_ref: "T-1", payload: { "result" => "suspect", "confidence" => 0.61 })
    ProviderFixture.create!(provider: "voice", lead_ref: "T-1", payload: { "has_sample" => false })
  end

  def verify(lead = @lead)
    VerificationRun.launch(lead).tap { perform_enqueued_jobs }.reload
  end

  test "a completed run issues a certificate with the evidence a buyer needs" do
    run = verify
    payload = run.certificate.payload

    assert_equal "review", payload.dig("verification", "verdict")
    assert_equal "https://cert.trustedform.example/abc", payload.dig("consent", "trusted_form_cert_url")
    assert_equal @lead.phone, payload.dig("lead", "phone")
    assert_equal "not_enabled", payload.dig("layers", "dnc", "state")
    assert_equal "not_applicable", payload.dig("layers", "voice", "state")
    assert_equal 0.61, payload.dig("layers", "anura", "evidence", "confidence")
    assert_equal 30, payload.dig("verification", "policy", "review_at")
    assert run.certificate.valid_certificate?
  end

  test "certificates cannot be edited once issued" do
    certificate = verify.certificate

    assert_raises(ActiveRecord::ReadOnlyRecord) { certificate.update!(digest: "x") }
  end

  test "editing the stored evidence is detected" do
    certificate = verify.certificate
    tampered = certificate.payload.deep_merge("verification" => { "verdict" => "accept" })
    Certificate.where(id: certificate.id).update_all(payload: tampered)

    checks = Certificate.find(certificate.id).checks
    assert_not checks["content_intact"]
    assert checks["signature_valid"]
  end

  test "each certificate is chained to the previous one for the account" do
    first = verify.certificate
    second_lead = Lead.create!(pixel: @lead.pixel, email: "b@example.com", phone: "+13105550999", captured_at: Time.current, fixture_ref: "T-1")
    second = verify(second_lead).certificate

    assert_nil first.previous_digest
    assert_equal first.digest, second.previous_digest
    assert second.checks["chain_intact"]
  end

  test "a halted run issues no certificate" do
    @lead.account.update!(credits_remaining: 0)

    assert_nil VerificationRun.launch(@lead).certificate
  end
end
