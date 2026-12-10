class Visit < ApplicationRecord
  belongs_to :pixel
  has_one :lead, dependent: :nullify

  validates :session_id, presence: true, uniqueness: { scope: :pixel_id }, length: { maximum: 64 }
  validates :page_url, :referrer, length: { maximum: 2048 }
  validates :user_agent, length: { maximum: 512 }
  validates :started_at, presence: true
end
