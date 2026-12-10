module Consensus
  class Engine
    Decision = Data.define(:verdict, :score, :reasons, :assessments)

    attr_reader :results, :policy

    def self.call(results, policy: Policy.default)
      new(results, policy).call
    end

    def initialize(results, policy)
      @results = results
      @policy = policy
    end

    def call
      assessments = results.map { |result| LayerAssessment.call(result, policy) }
      score = assessments.sum(&:points)

      Decision.new(
        verdict: verdict_for(assessments, score),
        score: score,
        reasons: reasons_for(assessments),
        assessments: assessments
      )
    end

    private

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
  end
end
