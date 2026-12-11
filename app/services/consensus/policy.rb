module Consensus
  class Policy
    ERROR_MODES = %w[review ignore].freeze

    attr_reader :review_at, :reject_at, :on_layer_error

    def self.default
      new(defaults)
    end

    def self.for(account)
      new(defaults.deep_merge(account.consensus_overrides.deep_symbolize_keys))
    end

    def self.defaults
      @defaults ||= Rails.application.config_for(:consensus).to_h.deep_symbolize_keys.freeze
    end

    def self.errors_for(overrides)
      overrides = overrides.deep_symbolize_keys
      config = defaults.deep_merge(overrides)
      errors = []

      unknown = overrides.fetch(:findings, {}).keys - defaults[:findings].keys
      errors << "has unknown findings: #{unknown.join(', ')}" if unknown.any?

      invalid = config[:findings].reject { |_, rule| rule == "hard_stop" || (rule.is_a?(Integer) && rule.between?(0, 100)) }
      errors << "#{invalid.keys.join(', ')} must be hard_stop or 0-100 points" if invalid.any?

      errors << "review threshold must be between 1 and the reject threshold" unless config[:review_at].to_i.between?(1, config[:reject_at].to_i - 1)
      errors << "on_layer_error must be one of #{ERROR_MODES.join(', ')}" unless ERROR_MODES.include?(config[:on_layer_error].to_s)
      errors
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
