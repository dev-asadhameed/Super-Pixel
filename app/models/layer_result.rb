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

  validates :layer, inclusion: { in: Layers::NAMES }, uniqueness: { scope: :verification_run_id }
  validates :outcome, presence: true, if: :completed?
  validates :outcome, absence: true, unless: :completed?

  def record!(result)
    assessment = Consensus::LayerAssessment.call(result, verification_run.policy)

    update!(
      state: result.state,
      findings: result.findings,
      details: result.details,
      completed_at: Time.current,
      **assessment.to_h.slice(:outcome, :points, :reason)
    )
    announce
  end

  def announce
    lead = verification_run.lead
    ActivityEvent.log("layer_result", account: lead.account, lead: lead, layer: layer, state: state, verdict: badge, detail: reason, points: points)
  end

  def badge
    return "skip" if not_enabled? || not_applicable?
    return "warn" if errored? || outcome_soft_flag?
    return "fail" if outcome_hard_stop?

    "pass"
  end

  def record_error!(message)
    record!(Layers::Result.new(layer: layer, state: :errored, findings: [], details: { "error" => message }))
  end

  def to_result
    Layers::Result.new(layer: layer, state: state.to_sym, findings: findings.map(&:to_sym), details: details)
  end
end
