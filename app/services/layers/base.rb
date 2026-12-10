module Layers
  class Base
    attr_reader :lead

    def self.call(lead)
      new(lead).call
    end

    def initialize(lead)
      @lead = lead
    end

    def call
      evaluate
    rescue ProviderUnavailable => error
      result(:errored, [], { "error" => error.message })
    end

    def layer
      self.class.name.demodulize.underscore
    end

    private

    def evaluate
      raise NotImplementedError
    end

    def payload
      @payload ||= ProviderFixture.payload_for(layer, lead) || raise(ProviderUnavailable, "#{layer} returned no response")
    end

    def completed(findings, details = payload)
      result(:completed, findings.compact.uniq, details)
    end

    def not_applicable(details = payload)
      result(:not_applicable, [], details)
    end

    def result(state, findings, details)
      Result.new(layer: layer, state: state, findings: findings, details: details)
    end
  end
end
