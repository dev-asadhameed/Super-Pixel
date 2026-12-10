module Layers
  class Anura < Base
    private

    def evaluate
      case payload["result"]
      when "bad" then completed([:anura_bad])
      when "suspect" then completed([payload["invalid_traffic_type"] == "human_fraud_farm" ? :anura_fraud_farm : :anura_suspect])
      else completed([])
      end
    end
  end
end
