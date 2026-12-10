class Lead < ApplicationRecord
  OUTCOMES = %w[accept review reject halted unverified].freeze

  belongs_to :account
  belongs_to :pixel
  belongs_to :visit, optional: true
  has_many :verification_runs, dependent: :destroy
  has_one :latest_run, -> { order(id: :desc) }, class_name: "VerificationRun"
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

  scope :with_provider_fixtures, -> { where(public_id: ProviderFixture.select(:lead_ref)) }
  scope :search, ->(term) {
    pattern = "%#{sanitize_sql_like(term.strip)}%"
    where(
      "leads.public_id ILIKE :pattern OR leads.first_name ILIKE :pattern OR leads.last_name ILIKE :pattern " \
      "OR leads.email ILIKE :pattern OR leads.phone ILIKE :pattern",
      pattern: pattern
    )
  }

  scope :with_outcome, ->(outcome) {
    latest = VerificationRun.select("MAX(id)").group(:lead_id)

    case outcome
    when "unverified" then where.missing(:verification_runs)
    when "halted" then joins(:verification_runs).where(verification_runs: { id: latest, status: "halted" })
    else joins(:verification_runs).where(verification_runs: { id: latest, verdict: outcome })
    end
  }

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
