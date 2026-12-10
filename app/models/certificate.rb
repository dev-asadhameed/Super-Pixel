class Certificate < ApplicationRecord
  belongs_to :account
  belongs_to :lead
  belongs_to :verification_run

  validates :public_id, :digest, :signature, :issued_at, presence: true

  def self.issue_for(run)
    run.lead.account.with_lock do
      previous = run.lead.account.certificates.order(:id).last
      public_id = "cert_#{SecureRandom.hex(10)}"
      issued_at = Time.current
      payload = JSON.parse(CertificatePayload.new(run, public_id: public_id, issued_at: issued_at, previous_digest: previous&.digest).to_h.to_json)
      digest = digest_of(payload)

      create!(
        account: run.lead.account,
        lead: run.lead,
        verification_run: run,
        public_id: public_id,
        payload: payload,
        digest: digest,
        signature: sign(digest),
        previous_digest: previous&.digest,
        issued_at: issued_at
      )
    end
  end

  def self.digest_of(payload)
    Digest::SHA256.hexdigest(JSON.generate(canonical(payload)))
  end

  def self.sign(digest)
    OpenSSL::HMAC.hexdigest("SHA256", Rails.application.key_generator.generate_key("consent-certificates"), digest)
  end

  def self.canonical(value)
    case value
    when Hash then value.map { |key, nested| [key.to_s, canonical(nested)] }.sort_by(&:first).to_h
    when Array then value.map { |nested| canonical(nested) }
    else value
    end
  end

  def to_param
    public_id
  end

  def readonly?
    persisted? || super
  end

  def checks
    {
      "content_intact" => self.class.digest_of(payload) == digest,
      "signature_valid" => ActiveSupport::SecurityUtils.secure_compare(self.class.sign(digest), signature),
      "chain_intact" => previous_digest == payload["previous_digest"] && previous_digest == previous&.digest
    }
  end

  def valid_certificate?
    checks.values.all?
  end

  def matches?(document)
    document.is_a?(Hash) && self.class.digest_of(document["payload"] || {}) == digest && document["digest"] == digest
  end

  def document
    { "payload" => payload, "digest" => digest, "signature" => signature }
  end

  private

  def previous
    account.certificates.where(id: ...id).order(:id).last
  end
end
