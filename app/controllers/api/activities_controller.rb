module Api
  class ActivitiesController < BaseController
    include ActionController::Live

    POLL_INTERVAL = 0.25
    MAX_DURATION = 60.seconds

    rate_limit to: 30, within: 1.minute, only: :show, with: -> { head :too_many_requests }

    def show
      lead = Lead.find_signed(params[:token], purpose: :activity)
      return head :not_found unless lead && lead.public_id == params[:lead_id]

      response.headers["Content-Type"] = "text/event-stream"
      response.headers["Cache-Control"] = "no-cache"
      response.headers["X-Accel-Buffering"] = "no"
      stream(lead, after: request.headers["Last-Event-ID"].to_i)
    end

    private

    def stream(lead, after:)
      sse = ActionController::Live::SSE.new(response.stream, retry: 2000)
      deadline = MAX_DURATION.from_now
      cursor = after

      loop do
        events = lead.activity_events.where("id > ?", cursor).order(:id).to_a
        events.each { |event| sse.write(event.data, event: event.kind, id: event.id) }
        cursor = events.last.id if events.any?

        break if events.any?(&:terminal?) || Time.current > deadline

        sleep POLL_INTERVAL
      end
    rescue ActionController::Live::ClientDisconnected
      nil
    ensure
      sse&.close
    end
  end
end
