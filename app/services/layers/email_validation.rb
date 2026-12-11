module Layers
  class EmailValidation < Base
    private

    def evaluate
      providers = payload.fetch("providers").values
      deliverable = providers.count { |provider| provider["deliverable"] }

      completed([
        (:email_undeliverable if deliverable.zero?),
        (:email_disagreement if deliverable.positive? && deliverable < providers.size),
        (:email_disposable if providers.any? { |provider| provider["disposable"] })
      ])
    end
  end
end
