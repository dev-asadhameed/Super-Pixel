class LeadIngestion
  class UnknownSession < StandardError; end

  attr_reader :pixel, :session_id, :attributes, :form_dwell_ms, :ip_address, :user_agent

  def initialize(pixel:, session_id:, attributes:, form_dwell_ms:, ip_address:, user_agent:)
    @pixel = pixel
    @session_id = session_id
    @attributes = attributes
    @form_dwell_ms = form_dwell_ms
    @ip_address = ip_address
    @user_agent = user_agent
  end

  def call
    visit = pixel.visits.find_by(session_id: session_id) or raise UnknownSession
    existing = pixel.leads.find_by(session_id: visit.session_id)
    return existing if existing

    lead = build_lead(visit)
    lead.save!
    ActivityEvent.log("lead_received", account: lead.account, lead: lead, pixel_id: pixel.public_id, form_dwell_ms: lead.form_dwell_ms)
    Verification.launch(lead)
    lead
  rescue ActiveRecord::RecordNotUnique
    pixel.leads.find_by!(session_id: visit.session_id)
  end

  private

  def build_lead(visit)
    pixel.leads.new(
      visit: visit,
      session_id: visit.session_id,
      ip_address: ip_address,
      user_agent: user_agent,
      landing_page_url: visit.page_url,
      trusted_form_cert_url: trusted_form_cert_url,
      form_dwell_ms: Integer(form_dwell_ms, exception: false),
      captured_at: Time.current,
      **attributes.slice(:first_name, :last_name, :email, :phone)
    ).tap { |lead| lead.fixture_ref = ProviderFixture.reference_for(lead) }
  end

  def trusted_form_cert_url
    attributes[:trusted_form_cert_url] || ("https://cert.trustedform.example/#{SecureRandom.hex(20)}" if attributes[:consent])
  end
end
