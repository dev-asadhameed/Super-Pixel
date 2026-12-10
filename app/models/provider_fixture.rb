class ProviderFixture < ApplicationRecord
  validates :provider, inclusion: { in: Account::MODULES }
  validates :lead_ref, presence: true, uniqueness: { scope: :provider }

  def self.payload_for(provider, lead)
    find_by(provider: provider, lead_ref: lead.fixture_ref)&.payload
  end
end
