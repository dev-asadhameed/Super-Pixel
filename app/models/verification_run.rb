class VerificationRun < ApplicationRecord
  belongs_to :lead
  has_many :layer_results, dependent: :destroy

  enum :status, { queued: "queued", running: "running", completed: "completed", halted: "halted" }, default: "queued"
  enum :verdict, { accept: "accept", review: "review", reject: "reject" }, prefix: true

  validates :verdict, presence: true, if: :completed?
end
