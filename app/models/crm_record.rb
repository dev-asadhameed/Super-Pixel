class CrmRecord < ApplicationRecord
  belongs_to :account

  normalizes :email, with: ->(email) { email.strip.downcase }
  normalizes :phone, with: ->(phone) { phone.gsub(/[^\d+]/, "") }

  validates :external_id, presence: true, uniqueness: { scope: :account_id }
end
