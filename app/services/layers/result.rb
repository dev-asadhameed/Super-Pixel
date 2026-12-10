module Layers
  Result = Data.define(:layer, :state, :findings, :details) do
    def completed?
      state == :completed
    end

    def errored?
      state == :errored
    end

    def not_applicable?
      state == :not_applicable
    end
  end
end
