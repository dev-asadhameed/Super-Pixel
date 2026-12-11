class ProviderFixture < ApplicationRecord
  FALLBACK_REF = "L-1001".freeze

  validates :provider, inclusion: { in: Layers::NAMES }
  validates :lead_ref, presence: true, uniqueness: { scope: :provider }

  def self.payload_for(provider, lead)
    payload = find_by(provider: provider, lead_ref: lead.fixture_ref)&.payload
    return payload unless payload && replayed_consent?(provider, lead, payload)

    payload.merge("page_url" => lead.landing_page_url)
  end

  def self.reference_for(lead)
    seeded = Lead.where(public_id: select(:lead_ref))
    seeded.where(phone: lead.phone).or(seeded.where(email: lead.email)).pick(:public_id) || FALLBACK_REF
  end

  def self.replayed_consent?(provider, lead, payload)
    provider == "trustedform" && lead.fixture_ref != lead.public_id && payload["status"] == "verified"
  end
  private_class_method :replayed_consent?
end
