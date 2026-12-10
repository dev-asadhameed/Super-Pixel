require "test_helper"

class PixelApiTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  ORIGIN = { "Origin" => "https://acme.example" }.freeze

  def start_visit(pixel: pixels(:acme_main), session_id: "sess_1", headers: ORIGIN)
    post api_visit_path, params: { pixel_id: pixel.public_id, session_id: session_id, page_url: "https://acme.example/quote" }, headers: headers, as: :json
  end

  def submit_lead(pixel: pixels(:acme_main), session_id: "sess_1", headers: ORIGIN, **fields)
    fields = { first_name: "Ann", last_name: "Lee", email: "ann@example.com", phone: "+1 310 555 0177", consent: "on" }.merge(fields)
    post api_leads_path, params: { pixel_id: pixel.public_id, session_id: session_id, form_dwell_ms: 21000, fields: fields }, headers: headers, as: :json
  end

  test "a lead is stored under the pixel's account and verification is queued" do
    start_visit
    assert_response :accepted

    assert_enqueued_jobs 2, only: LayerCheckJob do
      submit_lead
    end
    assert_response :created

    lead = Lead.find_by!(public_id: response.parsed_body["lead_id"])
    run = lead.verification_runs.sole
    states = run.layer_results.to_h { |result| [result.layer, result.state] }

    assert_equal accounts(:acme), lead.account
    assert_equal "+13105550177", lead.phone
    assert lead.trusted_form_cert_url.present?
    assert_equal "running", run.status
    assert_equal "pending", states["anura"]
    assert_equal "not_enabled", states["vpn_proxy"]

    perform_enqueued_jobs

    assert run.reload.completed?
    assert run.verdict.present?
  end

  test "an account id in the payload cannot redirect the lead to another account" do
    start_visit
    post api_leads_path, params: { pixel_id: pixels(:acme_main).public_id, session_id: "sess_1", account_id: accounts(:globex).id, fields: { email: "x@example.com", phone: "+13105550188" } }, headers: ORIGIN, as: :json

    assert_equal accounts(:acme), Lead.find_by!(public_id: response.parsed_body["lead_id"]).account
  end

  test "rejects unknown pixels, paused pixels and foreign origins" do
    post api_visit_path, params: { pixel_id: "px_nope", session_id: "s" }, headers: ORIGIN, as: :json
    assert_response :not_found

    pixels(:acme_main).update!(active: false)
    start_visit
    assert_response :not_found
    pixels(:acme_main).update!(active: true)

    start_visit(headers: { "Origin" => "https://evil.example" })
    assert_response :forbidden

    start_visit(headers: {})
    assert_response :forbidden
  end

  test "cors headers are only sent to origins some active pixel allows" do
    options api_visit_path, headers: ORIGIN
    assert_response :no_content
    assert_equal "https://acme.example", response.headers["Access-Control-Allow-Origin"]

    options api_visit_path, headers: { "Origin" => "https://evil.example" }
    assert_nil response.headers["Access-Control-Allow-Origin"]
  end

  test "oversized or malformed pixel input is refused" do
    start_visit(session_id: "s" * 65)
    assert_response :unprocessable_entity

    start_visit
    post api_leads_path, params: { pixel_id: pixels(:acme_main).public_id, session_id: "sess_1", form_dwell_ms: "soon", fields: { email: "x@example.com", phone: "+13105550188" } }, headers: ORIGIN, as: :json
    assert_response :created
    assert_nil Lead.find_by!(public_id: response.parsed_body["lead_id"]).form_dwell_ms
  end

  test "a lead without a recorded visit is refused" do
    submit_lead(session_id: "never_visited")

    assert_response :unprocessable_entity
  end

  test "replaying a submission returns the same lead without a second run" do
    start_visit
    submit_lead
    lead_id = response.parsed_body["lead_id"]

    assert_no_difference -> { Lead.count } do
      submit_lead(first_name: "Changed")
    end
    assert_response :ok
    assert_equal lead_id, response.parsed_body["lead_id"]
  end

  test "a demo lead replays the matching seed scenario" do
    Rails.application.load_seed
    pixel = Pixel.find_by!(public_id: "px_3b7c22")
    origin = { "Origin" => "https://medicare-help.example.com" }

    start_visit(pixel: pixel, headers: origin)
    submit_lead(pixel: pixel, headers: origin, email: "patricia.nguyen@gmail.com", phone: "+17135550173")
    perform_enqueued_jobs

    run = Lead.find_by!(public_id: response.parsed_body["lead_id"]).verification_runs.sole
    assert run.verdict_reject?
    assert_equal "hard_stop", run.layer_results.find_by!(layer: "duplicate_detection").outcome
  end

  test "the activity stream replays every layer and ends with the final verdict" do
    start_visit
    submit_lead
    activity_url = response.parsed_body["activity_url"]
    perform_enqueued_jobs

    get activity_url

    assert_response :success
    assert_equal "text/event-stream", response.media_type
    kinds = response.body.scan(/^event: (\w+)/).flatten
    assert_equal %w[lead_received run_started], kinds.first(2)
    assert_equal "final_verdict", kinds.last
    assert_equal Account::MODULES.size, kinds.count("layer_result")
    assert_match(/"verdict":"skip"/, response.body)
  end

  test "the stream resumes after the last event the browser saw" do
    start_visit
    submit_lead
    activity_url = response.parsed_body["activity_url"]
    perform_enqueued_jobs
    lead = Lead.find_by!(public_id: response.parsed_body["lead_id"])
    last_seen = lead.activity_events.order(:id).second_to_last

    get activity_url, headers: { "Last-Event-ID" => last_seen.id.to_s }

    assert_equal ["final_verdict"], response.body.scan(/^event: (\w+)/).flatten
  end

  test "the stream needs a valid token for that lead" do
    start_visit
    submit_lead
    lead_id = response.parsed_body["lead_id"]

    get api_lead_activity_path(lead_id, token: "forged")
    assert_response :not_found

    other = leads(:globex_lead)
    get api_lead_activity_path(lead_id, token: other.activity_token)
    assert_response :not_found
  end

  test "a lead without consent is rejected" do
    pixels(:acme_main).update!(enabled_modules: %w[anura dnc trustedform])
    start_visit
    submit_lead(consent: "")
    perform_enqueued_jobs

    run = Lead.find_by!(public_id: response.parsed_body["lead_id"]).verification_runs.sole
    assert run.verdict_reject?
    assert_match "consent", run.reasons.first.downcase
  end
end
