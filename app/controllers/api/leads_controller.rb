module Api
  class LeadsController < BaseController
    FIELDS = %i[first_name last_name email phone consent xxTrustedFormCertUrl].freeze

    rate_limit to: 20, within: 1.minute, only: :create, with: -> { head :too_many_requests }

    before_action :require_allowed_pixel

    def create
      lead = LeadIngestion.new(
        pixel: pixel,
        session_id: params[:session_id],
        attributes: lead_attributes,
        form_dwell_ms: params[:form_dwell_ms],
        ip_address: request.remote_ip,
        user_agent: request.user_agent
      ).call

      render json: {
        lead_id: lead.public_id,
        activity_url: api_lead_activity_url(lead, token: lead.activity_token)
      }, status: lead.previously_new_record? ? :created : :ok
    rescue LeadIngestion::UnknownSession
      render json: { error: "Unknown session; the pixel must record a visit first" }, status: :unprocessable_entity
    rescue ActiveRecord::RecordInvalid => error
      render json: { error: error.record.errors.full_messages }, status: :unprocessable_entity
    end

    private

    def lead_attributes
      fields = params.fetch(:fields, {}).permit(*FIELDS)

      {
        first_name: fields[:first_name],
        last_name: fields[:last_name],
        email: fields[:email].to_s,
        phone: fields[:phone].to_s,
        consent: ActiveModel::Type::Boolean.new.cast(fields[:consent]),
        trusted_form_cert_url: fields[:xxTrustedFormCertUrl].presence
      }
    end
  end
end
