module Layers
  class Voice < Base
    private

    def evaluate
      return not_applicable unless payload["has_sample"]

      case payload["verdict"]
      when "human_reused_actor" then completed([:voice_reused])
      when "synthetic" then completed([:voice_synthetic])
      else completed([])
      end
    end
  end
end
