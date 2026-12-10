class Lead < ApplicationRecord
  belongs_to :account
  belongs_to :pixel
  has_many :verification_runs, dependent: :destroy

  normalizes :email, with: ->(email) { email.strip.downcase }
  normalizes :phone, with: ->(phone) { phone.gsub(/[^\d+]/, "") }

  before_validation :assign_account, :assign_public_id, on: :create

  validates :public_id, presence: true, uniqueness: true
  validates :email, :phone, :captured_at, presence: true
  validate :pixel_belongs_to_account

  def to_param
    public_id
  end

  def full_name
    [first_name, last_name].compact.join(" ")
  end

  private

  def assign_account
    self.account ||= pixel&.account
  end

  def assign_public_id
    self.public_id ||= "L-#{SecureRandom.alphanumeric(8).upcase}"
  end

  def pixel_belongs_to_account
    errors.add(:pixel, "belongs to a different account") if pixel && pixel.account_id != account_id
  end
end
