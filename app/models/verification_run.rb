class VerificationRun < ApplicationRecord
  belongs_to :lead
  has_many :layer_results, dependent: :destroy

  enum :status, { queued: "queued", running: "running", completed: "completed", halted: "halted" }, default: "queued"
  enum :verdict, { accept: "accept", review: "review", reject: "reject" }, prefix: true

  validates :verdict, presence: true, if: :completed?

  def self.launch(lead)
    enabled = lead.pixel.active_modules

    run = transaction do
      create!(lead: lead, status: :running, started_at: Time.current).tap do |run|
        Account::MODULES.each do |layer|
          run.layer_results.create!(layer: layer, state: enabled.include?(layer) ? :pending : :not_enabled)
        end
      end
    end

    run.layer_results.pending.each { |layer_result| LayerCheckJob.perform_later(layer_result) }
    run.finalize_if_complete
    run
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
      layer_result.update!(assessment.to_h.slice(:outcome, :points, :reason))
    end

    update!(
      status: :completed,
      verdict: decision.verdict,
      score: decision.score,
      reasons: decision.reasons,
      completed_at: Time.current
    )
  end
end
