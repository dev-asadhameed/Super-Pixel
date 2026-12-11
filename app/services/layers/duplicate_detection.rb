module Layers
  class DuplicateDetection < Base
    private

    def evaluate
      match = exact_match || partial_match
      return completed([], {}) unless match

      finding = match == exact_match ? :exact_duplicate : :possible_duplicate
      completed([finding], details_for(match))
    end

    def exact_match
      @exact_match ||= crm_records.find_by(phone: lead.phone, email: lead.email) ||
        earlier_leads.find_by(phone: lead.phone, email: lead.email)
    end

    def partial_match
      crm_records.where(phone: lead.phone).or(crm_records.where(email: lead.email)).order(crm_created_at: :desc).first ||
        earlier_leads.where(phone: lead.phone).or(earlier_leads.where(email: lead.email)).order(captured_at: :desc).first
    end

    def crm_records
      lead.account.crm_records
    end

    def earlier_leads
      lead.account.leads.where.not(id: lead.id)
    end

    def details_for(match)
      crm = match.is_a?(CrmRecord)
      seen_at = crm ? match.crm_created_at : match.captured_at

      {
        "source" => crm ? "crm" : "lead",
        "matched_id" => crm ? match.external_id : match.public_id,
        "matched_on" => %w[phone email].select { |field| match[field] == lead[field] },
        "seen_at" => seen_at&.iso8601,
        "hours_apart" => seen_at && ((lead.captured_at - seen_at).abs / 1.hour).round(1)
      }
    end
  end
end
