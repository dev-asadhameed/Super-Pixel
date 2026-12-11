module Api
  class VisitsController < BaseController
    rate_limit to: 60, within: 1.minute, only: :create, with: -> { head :too_many_requests }

    before_action :require_allowed_pixel

    def create
      visit = pixel.visits.create_or_find_by!(session_id: params.require(:session_id)) do |new_visit|
        new_visit.ip_address = request.remote_ip
        new_visit.user_agent = request.user_agent
        new_visit.page_url = params[:page_url]
        new_visit.referrer = params[:referrer]
        new_visit.started_at = Time.current
      end

      if visit.previously_new_record?
        ActivityEvent.log("visit_recorded", account: pixel.account, pixel_id: pixel.public_id, page_url: visit.page_url, ip_address: visit.ip_address)
      end

      head :accepted
    rescue ActiveRecord::RecordInvalid => error
      render json: { error: error.record.errors.full_messages }, status: :unprocessable_entity
    end
  end
end
