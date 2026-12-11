class VerificationRun < ApplicationRecord
  belongs_to :lead
  has_many :layer_results, dependent: :destroy
  has_many :credit_ledger_entries, dependent: :nullify
  has_one :certificate, dependent: :restrict_with_exception

  enum :status, { queued: "queued", running: "running", completed: "completed", halted: "halted" }, default: "queued"
  enum :verdict, { accept: "accept", review: "review", reject: "reject" }, prefix: true

  validates :verdict, presence: true, if: :completed?

  def policy
    lead.account.consensus_policy
  end
end
