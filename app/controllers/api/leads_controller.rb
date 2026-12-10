module Api
  class LeadsController < BaseController
    rate_limit to: 20, within: 1.minute, only: :create, with: -> { head :too_many_requests }

    before_action :require_allowed_pixel

    def create
      lead = LeadIngestion.new(pixel: pixel, params: params, ip_address: request.remote_ip, user_agent: request.user_agent).call

      render json: { lead_id: lead.public_id }, status: lead.previously_new_record? ? :created : :ok
    rescue LeadIngestion::UnknownSession
      render json: { error: "Unknown session; the pixel must record a visit first" }, status: :unprocessable_entity
    rescue ActiveRecord::RecordInvalid => error
      render json: { error: error.record.errors.full_messages }, status: :unprocessable_entity
    end
  end
end
