class ProviderFixture < ApplicationRecord
  validates :provider, inclusion: { in: Account::MODULES }
  validates :lead_ref, presence: true, uniqueness: { scope: :provider }
end
