module Consensus
  class LayerAssessment
    Assessment = Data.define(:layer, :state, :outcome, :points, :reason)

    attr_reader :result, :policy

    def self.call(result, policy)
      new(result, policy).call
    end

    def initialize(result, policy)
      @result = result
      @policy = policy
    end

    def call
      return assessment(nil, 0, state_reason) unless result.completed?

      if hard_stops.any?
        assessment(:hard_stop, 0, describe(hard_stops))
      elsif weighted.any?
        assessment(:soft_flag, weighted.first.last, describe(weighted.map(&:first)))
      else
        assessment(:pass, 0, "Passed")
      end
    end

    private

    def rules
      @rules ||= result.findings.index_with { |finding| policy.rule_for(finding) }
    end

    def hard_stops
      rules.select { |_, rule| rule == :hard_stop }.keys
    end

    def weighted
      rules.except(*hard_stops).select { |_, points| points.positive? }.sort_by { |_, points| -points }
    end

    def assessment(outcome, points, reason)
      Assessment.new(layer: result.layer, state: result.state, outcome: outcome, points: points, reason: reason)
    end

    def describe(findings)
      findings.map { |finding| I18n.t(finding, scope: :findings) }.to_sentence
    end

    def state_reason
      case result.state
      when :not_enabled then "Not enabled for this account"
      when :not_applicable then "Not applicable to this lead"
      when :errored then result.details["error"] || "Provider unavailable"
      end
    end
  end
end
