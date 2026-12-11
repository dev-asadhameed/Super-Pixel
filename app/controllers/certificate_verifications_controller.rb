class CertificateVerificationsController < ApplicationController
  MAX_DOCUMENT_BYTES = 1.megabyte

  allow_unauthenticated_access
  skip_forgery_protection only: :create

  def show
    @certificate = Certificate.find_by!(public_id: params[:id])

    respond_to do |format|
      format.html
      format.json { render json: summary(@certificate) }
    end
  end

  def create
    document = parse_document
    certificate = Certificate.find_by!(public_id: document.dig("payload", "certificate_id"))

    render json: summary(certificate).merge("document_matches_registry" => certificate.matches?(document))
  rescue JSON::ParserError
    render json: { error: "Body must be a certificate JSON document" }, status: :bad_request
  end

  private

  def parse_document
    raise JSON::ParserError if request.content_length.to_i > MAX_DOCUMENT_BYTES

    JSON.parse(request.raw_post).tap { |document| raise JSON::ParserError unless document.is_a?(Hash) }
  end

  def summary(certificate)
    {
      "certificate_id" => certificate.public_id,
      "issued_at" => certificate.issued_at.iso8601,
      "verdict" => certificate.payload.dig("verification", "verdict"),
      "digest" => certificate.digest,
      "valid" => certificate.valid_certificate?,
      "checks" => certificate.checks
    }
  end
end
