class Verification
  attr_reader :run

  delegate :lead, to: :run

  def self.launch(lead)
    run = VerificationRun.create!(lead: lead)
    new(run).start
    run
  end

  def self.complete(run)
    new(run).complete_if_ready
  end

  def initialize(run)
    @run = run
  end

  def start
    enabled = lead.pixel.active_modules
    cost = Credits.cost_of(enabled)

    if lead.account.reserve_credits(cost, run: run)
      begin_layers(enabled, cost)
    else
      halt("Out of credits: this check needs #{cost}, the account has #{lead.account.credits_remaining}")
    end
  end

  def complete_if_ready
    run.with_lock do
      finalize if run.running? && run.layer_results.pending.none?
    end
  end

  private

  def begin_layers(enabled, cost)
    run.transaction do
      run.update!(status: :running, started_at: Time.current, credits_charged: cost)

      Layers::NAMES.each do |layer|
        run.layer_results.create!(layer: layer, state: enabled.include?(layer) ? :pending : :not_enabled)
      end
    end

    run.layer_results.pending.each { |layer_result| LayerCheckJob.perform_later(layer_result) }
    complete_if_ready
  end

  def halt(reason)
    run.update!(status: :halted, reasons: [reason], completed_at: Time.current)
  end

  def finalize
    results = run.layer_results.to_a
    decision = Consensus::Engine.call(results.map(&:to_result), policy: run.policy)

    decision.assessments.zip(results).each do |assessment, layer_result|
      layer_result.update!(
        credits_charged: layer_result.completed? ? Credits.cost_of(layer_result.layer) : 0,
        **assessment.to_h.slice(:outcome, :points, :reason)
      )
    end

    refund = Credits.cost_of(results.select { |result| result.not_applicable? || result.errored? }.map(&:layer))
    lead.account.refund_credits(refund, run: run)

    run.update!(
      status: :completed,
      verdict: decision.verdict,
      score: decision.score,
      reasons: decision.reasons,
      credits_charged: run.credits_charged - refund,
      completed_at: Time.current
    )

    Certificate.issue_for(run)
  end
end
