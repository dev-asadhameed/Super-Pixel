class LeadIngestion
  class UnknownSession < StandardError; end

  FIELDS = %i[first_name last_name email phone consent xxTrustedFormCertUrl].freeze

  attr_reader :pixel, :params, :ip_address, :user_agent

  def initialize(pixel:, params:, ip_address:, user_agent:)
    @pixel = pixel
    @params = params
    @ip_address = ip_address
    @user_agent = user_agent
  end

  def call
    visit = pixel.visits.find_by(session_id: params[:session_id]) or raise UnknownSession
    existing = pixel.leads.find_by(session_id: visit.session_id)
    return existing if existing

    lead = build_lead(visit)
    lead.save!
    VerificationRun.launch(lead)
    lead
  rescue ActiveRecord::RecordNotUnique
    pixel.leads.find_by!(session_id: visit.session_id)
  end

  private

  def fields
    @fields ||= params.fetch(:fields, {}).permit(*FIELDS)
  end

  def build_lead(visit)
    pixel.leads.new(
      visit: visit,
      session_id: visit.session_id,
      first_name: fields[:first_name],
      last_name: fields[:last_name],
      email: fields[:email].to_s,
      phone: fields[:phone].to_s,
      ip_address: ip_address,
      user_agent: user_agent,
      landing_page_url: visit.page_url,
      trusted_form_cert_url: trusted_form_cert_url,
      form_dwell_ms: params[:form_dwell_ms],
      captured_at: Time.current
    ).tap { |lead| lead.fixture_ref = ProviderFixture.reference_for(lead) }
  end

  def trusted_form_cert_url
    fields[:xxTrustedFormCertUrl].presence || ("https://cert.trustedform.example/#{SecureRandom.hex(20)}" if consented?)
  end

  def consented?
    ActiveModel::Type::Boolean.new.cast(fields[:consent])
  end
end
