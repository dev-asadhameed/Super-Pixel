module Consensus
  class Engine
    Decision = Data.define(:verdict, :score, :reasons, :assessments)
    Assessment = Data.define(:layer, :state, :outcome, :points, :reason)

    attr_reader :results, :policy

    def self.call(results, policy: Policy.default)
      new(results, policy).call
    end

    def initialize(results, policy)
      @results = results
      @policy = policy
    end

    def call
      assessments = results.map { |result| assess(result) }
      score = assessments.sum(&:points)

      Decision.new(
        verdict: verdict_for(assessments, score),
        score: score,
        reasons: reasons_for(assessments),
        assessments: assessments
      )
    end

    private

    def assess(result)
      return assessment(result, nil, 0, state_reason(result)) unless result.completed?

      rules = result.findings.index_with { |finding| policy.rule_for(finding) }
      hard_stops = rules.select { |_, rule| rule == :hard_stop }.keys
      weighted = rules.except(*hard_stops).select { |_, points| points.positive? }.sort_by { |_, points| -points }

      if hard_stops.any?
        assessment(result, :hard_stop, 0, describe(hard_stops))
      elsif weighted.any?
        assessment(result, :soft_flag, weighted.first.last, describe(weighted.map(&:first)))
      else
        assessment(result, :pass, 0, "Passed")
      end
    end

    def assessment(result, outcome, points, reason)
      Assessment.new(layer: result.layer, state: result.state, outcome: outcome, points: points, reason: reason)
    end

    def verdict_for(assessments, score)
      return :reject if assessments.any? { |a| a.outcome == :hard_stop }
      return :reject if score >= policy.reject_at
      return :review if score >= policy.review_at
      return :review if policy.review_on_error? && assessments.any? { |a| a.state == :errored }

      :accept
    end

    def reasons_for(assessments)
      hard_stops = assessments.select { |a| a.outcome == :hard_stop }.map { |a| "#{a.reason} (#{a.layer})" }
      flags = assessments.select { |a| a.outcome == :soft_flag }.sort_by { |a| -a.points }.map { |a| "#{a.reason} (#{a.layer}, +#{a.points})" }
      errors = assessments.select { |a| a.state == :errored }.map { |a| "#{a.layer} unavailable" }

      reasons = hard_stops + flags + errors
      reasons.presence || ["All enabled layers passed"]
    end

    def describe(findings)
      findings.map { |finding| I18n.t(finding, scope: :findings) }.to_sentence
    end

    def state_reason(result)
      case result.state
      when :not_enabled then "Not enabled for this account"
      when :not_applicable then "Not applicable to this lead"
      when :errored then result.details["error"] || "Provider unavailable"
      end
    end
  end
end
