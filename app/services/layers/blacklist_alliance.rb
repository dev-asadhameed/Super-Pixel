module Layers
  class BlacklistAlliance < Base
    private

    def evaluate
      case payload["status"]
      when "litigator" then completed([:litigator])
      when "suspected" then completed([:suspected_litigator])
      else completed([])
      end
    end
  end
end
