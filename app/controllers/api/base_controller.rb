module Api
  class BaseController < ActionController::API
    before_action :set_cors_headers

    def preflight
      head :no_content
    end

    private

    def pixel
      @pixel ||= Pixel.active.find_by(public_id: params[:pixel_id])
    end

    def require_allowed_pixel
      if pixel.nil?
        render json: { error: "Unknown pixel" }, status: :not_found
      elsif !pixel.allows_host?(request_host)
        render json: { error: "Origin not allowed for this pixel" }, status: :forbidden
      end
    end

    def request_host
      URI(request.origin || request.referer || "").host
    rescue URI::InvalidURIError
      nil
    end

    def set_cors_headers
      return if request.origin.blank? || !Pixel.active.any? { |candidate| candidate.allows_host?(request_host) }

      response.set_header("Access-Control-Allow-Origin", request.origin)
      response.set_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
      response.set_header("Access-Control-Allow-Headers", "Content-Type")
      response.set_header("Vary", "Origin")
    end
  end
end
