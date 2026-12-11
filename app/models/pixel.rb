class Pixel < ApplicationRecord
  belongs_to :account
  has_many :leads, dependent: :restrict_with_error
  has_many :visits, dependent: :delete_all

  normalizes :allowed_domains, with: ->(domains) {
    domains.map { |domain| domain.to_s.strip.downcase.sub(%r{\Ahttps?://}, "").split("/").first }.compact_blank.uniq
  }

  before_validation :assign_public_id, on: :create

  scope :active, -> { where(active: true) }

  validates :name, presence: true, length: { maximum: 100 }
  validates :public_id, presence: true, uniqueness: true
  validates :allowed_domains, presence: true
  validate :modules_within_account

  def to_param
    public_id
  end

  def active_modules
    enabled_modules & account.enabled_modules
  end

  def allows_host?(host)
    host.present? && allowed_domains.any? { |domain| host == domain || host.end_with?(".#{domain}") }
  end

  private

  def assign_public_id
    self.public_id ||= "px_#{SecureRandom.hex(3)}"
  end

  def modules_within_account
    return unless account

    extra = enabled_modules - account.enabled_modules
    errors.add(:enabled_modules, "not on the account's plan: #{extra.join(', ')}") if extra.any?
  end
end
