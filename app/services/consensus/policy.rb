module Consensus
  class Policy
    attr_reader :review_at, :reject_at, :on_layer_error

    def self.default
      new(Rails.application.config_for(:consensus))
    end

    def initialize(config)
      @review_at = config.fetch(:review_at).to_i
      @reject_at = config.fetch(:reject_at).to_i
      @on_layer_error = config.fetch(:on_layer_error).to_s
      @rules = config.fetch(:findings).to_h.transform_keys(&:to_sym)
    end

    def rule_for(finding)
      rule = @rules.fetch(finding.to_sym, 0)
      rule.to_s == "hard_stop" ? :hard_stop : rule.to_i
    end

    def review_on_error?
      on_layer_error == "review"
    end
  end
end
