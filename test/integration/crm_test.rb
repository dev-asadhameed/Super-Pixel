require "test_helper"

class CrmTest < ActionDispatch::IntegrationTest
  setup do
    @accepted = leads(:acme_lead)
    @rejected = Lead.create!(pixel: pixels(:acme_main), first_name: "Rex", last_name: "Stone", email: "rex@example.com", phone: "+13105550404", captured_at: Time.current)

    VerificationRun.create!(lead: @accepted, status: :completed, verdict: :accept, score: 0)
    VerificationRun.create!(lead: @rejected, status: :completed, verdict: :accept, score: 0)
    latest = VerificationRun.create!(lead: @rejected, status: :completed, verdict: :reject, score: 0, reasons: ["Number is on a Do-Not-Call registry (dnc)"])
    latest.layer_results.create!(layer: "dnc", state: :completed, outcome: :hard_stop, reason: "Number is on a Do-Not-Call registry")
    latest.layer_results.create!(layer: "voice", state: :not_applicable, reason: "Not applicable to this lead")

    ActivityEvent.log("lead_received", account: accounts(:acme), lead: @rejected, pixel_id: "px_acme01")
    ActivityEvent.log("lead_received", account: accounts(:globex), lead: leads(:globex_lead), pixel_id: "px_glob01")

    sign_in_as users(:acme_member)
  end

  def listed_ids
    css_select("tbody td:first-child a").map(&:text)
  end

  test "leads are paged with next and previous links" do
    55.times { |i| Lead.create!(pixel: pixels(:acme_main), email: "bulk#{i}@example.com", phone: "+1310555#{1000 + i}", captured_at: i.minutes.ago) }

    get leads_path
    assert_response :success
    assert_select "tbody tr", Page::SIZE
    assert_select "a", text: "Next →"
    assert_select "a", text: "← Previous", count: 0

    get leads_path(page: 2)
    assert_select "tbody tr", 7
    assert_select "a", text: "← Previous"
    assert_select "a", text: "Next →", count: 0
  end

  test "searches by name, email, phone or lead id" do
    get leads_path(q: "rex@")
    assert_equal [@rejected.public_id], listed_ids

    get leads_path(q: "0101")
    assert_equal [@accepted.public_id], listed_ids
  end

  test "filters by the verdict of the latest run" do
    get leads_path(outcome: "reject")
    assert_equal [@rejected.public_id], listed_ids

    get leads_path(outcome: "accept")
    assert_equal [@accepted.public_id], listed_ids
  end

  test "filtering by another account's pixel returns nothing" do
    get leads_path(pixel: pixels(:globex_main).public_id)

    assert_empty listed_ids
  end

  test "lead page shows the per-layer breakdown and timeline" do
    get lead_path(@rejected)

    assert_select "td", text: "Dnc"
    assert_select "td", text: "Not applicable"
    assert_select ".timeline li", 1
    assert_select "li", text: /Do-Not-Call/
  end

  test "activity timeline only shows the user's own account" do
    get activities_path

    assert_select ".timeline li", 1
    assert_select "a", text: @rejected.public_id
    assert_select "a", text: leads(:globex_lead).public_id, count: 0
  end
end
