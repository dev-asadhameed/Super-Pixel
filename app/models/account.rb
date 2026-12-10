class Account < ApplicationRecord
  MODULES = %w[
    vpn_proxy anura trustedform blacklist_alliance dnc
    phone_validation email_validation enrichment duplicate_detection voice
  ].freeze

  has_many :users, dependent: :destroy
  has_many :pixels, dependent: :destroy
  has_many :leads, dependent: :destroy
  has_many :verification_runs, through: :leads
  has_many :crm_records, dependent: :destroy

  enum :status, { active: "active", past_due: "past_due", suspended: "suspended" }, default: "active"

  validates :slug, presence: true, uniqueness: true
  validates :name, :plan, presence: true
  validates :credits_remaining, numericality: { greater_than_or_equal_to: 0 }
  validate :modules_are_known

  def module_enabled?(name)
    enabled_modules.include?(name.to_s)
  end

  private

  def modules_are_known
    unknown = enabled_modules - MODULES
    errors.add(:enabled_modules, "contains unknown modules: #{unknown.join(', ')}") if unknown.any?
  end
end
