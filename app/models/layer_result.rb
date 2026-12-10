class LayerResult < ApplicationRecord
  belongs_to :verification_run

  enum :state, {
    pending: "pending",
    not_enabled: "not_enabled",
    not_applicable: "not_applicable",
    completed: "completed",
    errored: "errored"
  }, default: "pending"

  enum :outcome, { pass: "pass", soft_flag: "soft_flag", hard_stop: "hard_stop" }, prefix: true

  validates :layer, inclusion: { in: Account::MODULES }, uniqueness: { scope: :verification_run_id }
  validates :outcome, presence: true, if: :completed?
  validates :outcome, absence: true, unless: :completed?
end
