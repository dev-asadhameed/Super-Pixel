class Account < ApplicationRecord
  MODULES = Layers::NAMES

  has_many :users, dependent: :destroy
  has_many :pixels, dependent: :destroy
  has_many :leads, dependent: :destroy
  has_many :verification_runs, through: :leads
  has_many :crm_records, dependent: :destroy
  has_many :credit_ledger_entries, dependent: :destroy
  has_many :certificates, dependent: :restrict_with_exception
  has_many :activity_events, dependent: :delete_all

  enum :status, { active: "active", past_due: "past_due", suspended: "suspended" }, default: "active"

  validates :slug, presence: true, uniqueness: true
  validates :name, :plan, presence: true
  validates :credits_remaining, numericality: { greater_than_or_equal_to: 0 }
  validate :modules_are_known
  validate :consensus_overrides_are_valid

  def to_param
    slug
  end

  def module_enabled?(name)
    enabled_modules.include?(name.to_s)
  end

  def consensus_policy
    Consensus::Policy.for(self)
  end

  def reserve_credits(amount, run:)
    with_lock do
      next false if suspended? || credits_remaining < amount

      record_credits(:reservation, -amount, run, "Reserved for #{run.lead.public_id}") if amount.positive?
      true
    end
  end

  def refund_credits(amount, run:)
    return if amount.zero?

    with_lock { record_credits(:refund, amount, run, "Unused layers on #{run.lead.public_id}") }
  end

  private

  def record_credits(kind, amount, run, description)
    update!(credits_remaining: credits_remaining + amount)
    credit_ledger_entries.create!(kind: kind, amount: amount, balance_after: credits_remaining, verification_run: run, description: description)
  end

  def consensus_overrides_are_valid
    Consensus::Policy.errors_for(consensus_overrides).each { |message| errors.add(:consensus_overrides, message) }
  end

  def modules_are_known
    unknown = enabled_modules - MODULES
    errors.add(:enabled_modules, "contains unknown modules: #{unknown.join(', ')}") if unknown.any?
  end
end
