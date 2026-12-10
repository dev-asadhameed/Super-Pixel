class Visit < ApplicationRecord
  belongs_to :pixel
  has_one :lead, dependent: :nullify

  validates :session_id, presence: true, uniqueness: { scope: :pixel_id }
  validates :started_at, presence: true
end
