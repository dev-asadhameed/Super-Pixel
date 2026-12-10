module Api
  class VisitsController < BaseController
    rate_limit to: 60, within: 1.minute, only: :create, with: -> { head :too_many_requests }

    before_action :require_allowed_pixel

    def create
      pixel.visits.create_or_find_by!(session_id: params.require(:session_id)) do |visit|
        visit.ip_address = request.remote_ip
        visit.user_agent = request.user_agent
        visit.page_url = params[:page_url]
        visit.referrer = params[:referrer]
        visit.started_at = Time.current
      end

      head :accepted
    rescue ActiveRecord::RecordInvalid => error
      render json: { error: error.record.errors.full_messages }, status: :unprocessable_entity
    end
  end
end
