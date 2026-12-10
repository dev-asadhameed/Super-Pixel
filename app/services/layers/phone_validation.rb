module Layers
  class PhoneValidation < Base
    private

    def evaluate
      providers = payload.fetch("providers").values
      valid = providers.select { |provider| provider["valid"] }
      voip = valid.count { |provider| provider["line_type"] == "voip" }

      completed([
        (:phone_invalid if valid.size * 2 < providers.size),
        (:phone_disagreement if valid.size * 2 >= providers.size && valid.size < providers.size),
        (:phone_voip if valid.any? && voip * 2 > valid.size)
      ])
    end
  end
end
