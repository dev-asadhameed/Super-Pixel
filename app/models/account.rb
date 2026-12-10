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
  validate :consensus_overrides_are_valid

  def module_enabled?(name)
    enabled_modules.include?(name.to_s)
  end

  def consensus_policy
    Consensus::Policy.for(self)
  end

  private

  def consensus_overrides_are_valid
    Consensus::Policy.errors_for(consensus_overrides).each { |message| errors.add(:consensus_overrides, message) }
  end

  def modules_are_known
    unknown = enabled_modules - MODULES
    errors.add(:enabled_modules, "contains unknown modules: #{unknown.join(', ')}") if unknown.any?
  end
end
