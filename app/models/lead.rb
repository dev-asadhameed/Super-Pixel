class Lead < ApplicationRecord
  belongs_to :account
  belongs_to :pixel
  belongs_to :visit, optional: true
  has_many :verification_runs, dependent: :destroy
  has_many :certificates, dependent: :restrict_with_exception
  has_many :activity_events, dependent: :delete_all

  normalizes :email, with: ->(email) { email.strip.downcase }
  normalizes :phone, with: ->(phone) { phone.gsub(/[^\d+]/, "") }

  before_validation :assign_account, :assign_public_id, on: :create

  validates :public_id, presence: true, uniqueness: true
  validates :email, :phone, :captured_at, presence: true
  validates :first_name, :last_name, length: { maximum: 100 }
  validates :email, length: { maximum: 254 }
  validates :phone, length: { maximum: 32 }
  validates :user_agent, length: { maximum: 512 }
  validates :landing_page_url, length: { maximum: 2048 }
  validates :form_dwell_ms, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
  validate :pixel_belongs_to_account

  def to_param
    public_id
  end

  def activity_token
    signed_id(purpose: :activity, expires_in: 30.minutes)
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
