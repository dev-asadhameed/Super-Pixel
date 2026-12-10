class PoliciesController < ApplicationController
  allow_roles :account_admin

  def edit
    @defaults = Consensus::Policy.defaults
    @overrides = current_account.consensus_overrides
  end

  def update
    if current_account.update(consensus_overrides: overrides)
      redirect_to edit_policy_path, notice: "Policy updated."
    else
      @defaults = Consensus::Policy.defaults
      @overrides = overrides
      flash.now[:alert] = current_account.errors.full_messages.to_sentence
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def overrides
    attrs = params.require(:policy).permit(:review_at, :reject_at, :on_layer_error, findings: {})

    {
      "review_at" => cast(attrs[:review_at]),
      "reject_at" => cast(attrs[:reject_at]),
      "on_layer_error" => attrs[:on_layer_error],
      "findings" => attrs.fetch(:findings, {}).to_h.compact_blank.transform_values { |value| cast(value) }
    }.compact_blank
  end

  def cast(value)
    value.to_s.strip.match?(/\A\d+\z/) ? value.to_i : value.to_s.strip.presence
  end
end
