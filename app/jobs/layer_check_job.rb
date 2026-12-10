class LayerCheckJob < ApplicationJob
  queue_as :default

  retry_on StandardError, wait: 1.second, attempts: 3 do |job, error|
    layer_result = job.arguments.first
    layer_result.record_error!(error.message) if layer_result.reload.pending?
    Verification.complete(layer_result.verification_run)
  end

  def perform(layer_result)
    return unless layer_result.pending?

    layer_result.record!(Layers.for(layer_result.layer).call(layer_result.verification_run.lead))
    Verification.complete(layer_result.verification_run)
  end
end
