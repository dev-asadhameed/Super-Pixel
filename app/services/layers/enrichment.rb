module Layers
  class Enrichment < Base
    private

    def evaluate
      sources = payload.values.grep(Hash)
      matched = sources.select { |source| source["matched"] }

      completed([finding_for(sources, matched)])
    end

    def finding_for(sources, matched)
      if matched.empty?
        :identity_unresolved
      elsif matched.size < sources.size
        :single_source_identity
      elsif matched.map { |source| source.values_at("address", "age_band") }.uniq.size > 1
        :enrichment_disagreement
      elsif matched.none? { |source| source["match_to_lead"] }
        :identity_mismatch
      elsif matched.any? { |source| !source["match_to_lead"] }
        :enrichment_disagreement
      end
    end
  end
end
