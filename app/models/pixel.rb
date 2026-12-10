class Pixel < ApplicationRecord
  belongs_to :account
  has_many :leads, dependent: :restrict_with_error

  before_validation :assign_public_id, on: :create

  validates :name, presence: true, length: { maximum: 100 }
  validates :public_id, presence: true, uniqueness: true
  validate :modules_within_account

  def active_modules
    enabled_modules & account.enabled_modules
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
