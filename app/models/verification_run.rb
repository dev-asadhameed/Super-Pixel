class VerificationRun < ApplicationRecord
  belongs_to :lead
  has_many :layer_results, dependent: :destroy
  has_many :credit_ledger_entries, dependent: :nullify
  has_one :certificate, dependent: :restrict_with_exception

  enum :status, { queued: "queued", running: "running", completed: "completed", halted: "halted" }, default: "queued"
  enum :verdict, { accept: "accept", review: "review", reject: "reject" }, prefix: true

  validates :verdict, presence: true, if: :completed?

  def self.launch(lead)
    enabled = lead.pixel.active_modules
    cost = Credits.cost_of(enabled)
    run = create!(lead: lead)

    if lead.account.reserve_credits(cost, run: run)
      run.start(enabled, cost)
    else
      run.halt("Out of credits: this check needs #{cost}, the account has #{lead.account.credits_remaining}")
    end

    run
  end

  def start(enabled, cost)
    transaction do
      update!(status: :running, started_at: Time.current, credits_charged: cost)

      Account::MODULES.each do |layer|
        layer_results.create!(layer: layer, state: enabled.include?(layer) ? :pending : :not_enabled)
      end
    end

    layer_results.pending.each { |layer_result| LayerCheckJob.perform_later(layer_result) }
    finalize_if_complete
  end

  def halt(reason)
    update!(status: :halted, reasons: [reason], completed_at: Time.current)
  end

  def policy
    lead.account.consensus_policy
  end

  def finalize_if_complete
    with_lock do
      finalize! if running? && layer_results.pending.none?
    end
  end

  private

  def finalize!
    results = layer_results.to_a
    decision = Consensus::Engine.call(results.map(&:to_result), policy: policy)

    decision.assessments.zip(results).each do |assessment, layer_result|
      layer_result.update!(
        credits_charged: layer_result.completed? ? Credits.cost_of(layer_result.layer) : 0,
        **assessment.to_h.slice(:outcome, :points, :reason)
      )
    end

    refund = Credits.cost_of(results.select { |result| result.not_applicable? || result.errored? }.map(&:layer))
    lead.account.refund_credits(refund, run: self)

    update!(
      status: :completed,
      verdict: decision.verdict,
      score: decision.score,
      reasons: decision.reasons,
      credits_charged: credits_charged - refund,
      completed_at: Time.current
    )

    Certificate.issue_for(self)
  end
end
