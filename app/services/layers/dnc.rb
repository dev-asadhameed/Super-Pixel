module Layers
  class Dnc < Base
    private

    def evaluate
      completed([
        (:dnc_listed if payload["dnc_status"] == "dnc_listed" || payload["national_dnc"] || payload["state_dnc"]),
        (:internal_dnc if payload["dnc_status"] == "internal_dnc" || payload["internal_dnc"]),
        (:callback_window_closed unless payload["callback_window_open"])
      ])
    end
  end
end
