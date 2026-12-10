module Layers
  class Trustedform < Base
    private

    def evaluate
      return completed([:consent_missing], {}) if lead.trusted_form_cert_url.blank?
      return completed([:consent_missing]) if payload["status"] == "not_found"

      completed([
        (:consent_mismatch if mismatch?),
        (:consent_expired if expired?),
        (:consent_page_mismatch if page_mismatch?),
        (:consent_language_missing unless payload["consent_language_present"])
      ])
    end

    def mismatch?
      payload["status"] == "mismatch" || !payload["matches_phone"] || !payload["matches_email"]
    end

    def expired?
      payload["status"] == "expired" || Time.zone.parse(payload["expires_at"].to_s)&.before?(lead.captured_at)
    end

    def page_mismatch?
      return false if lead.landing_page_url.blank? || payload["page_url"].blank?

      URI(payload["page_url"]).host != URI(lead.landing_page_url).host
    end
  end
end
