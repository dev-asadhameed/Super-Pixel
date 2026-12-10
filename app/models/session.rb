class Session < ApplicationRecord
  IDLE_TIMEOUT = 12.hours
  LIFETIME = 14.days

  belongs_to :user

  scope :stale, -> { where(updated_at: ...IDLE_TIMEOUT.ago).or(where(created_at: ...LIFETIME.ago)) }

  def expired?
    updated_at < IDLE_TIMEOUT.ago || created_at < LIFETIME.ago
  end
end
