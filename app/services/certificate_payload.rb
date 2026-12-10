class CertificatePayload
  attr_reader :run, :lead, :public_id, :issued_at, :previous_digest

  def initialize(run, public_id:, issued_at:, previous_digest:)
    @run = run
    @lead = run.lead
    @public_id = public_id
    @issued_at = issued_at
    @previous_digest = previous_digest
  end

  def to_h
    {
      certificate_id: public_id,
      issued_at: issued_at.iso8601,
      previous_digest: previous_digest,
      account: { id: lead.account.slug, name: lead.account.name },
      pixel_id: lead.pixel.public_id,
      lead: lead_section,
      visit: visit_section,
      consent: consent_section,
      verification: verification_section,
      layers: layers_section
    }
  end

  private

  def lead_section
    {
      id: lead.public_id,
      first_name: lead.first_name,
      last_name: lead.last_name,
      email: lead.email,
      phone: lead.phone,
      ip_address: lead.ip_address,
      user_agent: lead.user_agent,
      landing_page_url: lead.landing_page_url,
      form_dwell_ms: lead.form_dwell_ms,
      captured_at: lead.captured_at.iso8601
    }
  end

  def visit_section
    return unless lead.visit

    {
      session_id: lead.visit.session_id,
      ip_address: lead.visit.ip_address,
      page_url: lead.visit.page_url,
      referrer: lead.visit.referrer,
      started_at: lead.visit.started_at.iso8601
    }
  end

  def consent_section
    trustedform = run.layer_results.find_by(layer: "trustedform")

    {
      trusted_form_cert_url: lead.trusted_form_cert_url,
      trustedform_state: trustedform&.state,
      trustedform_evidence: trustedform&.details
    }
  end

  def verification_section
    policy = run.policy

    {
      run_id: run.id,
      started_at: run.started_at&.iso8601,
      completed_at: run.completed_at&.iso8601,
      verdict: run.verdict,
      score: run.score,
      reasons: run.reasons,
      credits_charged: run.credits_charged,
      policy: {
        review_at: policy.review_at,
        reject_at: policy.reject_at,
        on_layer_error: policy.on_layer_error,
        account_overrides: lead.account.consensus_overrides
      }
    }
  end

  def layers_section
    run.layer_results.order(:layer).to_h do |result|
      [result.layer, {
        state: result.state,
        outcome: result.outcome,
        points: result.points,
        reason: result.reason,
        findings: result.findings,
        evidence: result.details,
        checked_at: result.completed_at&.iso8601
      }]
    end
  end
end
