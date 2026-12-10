module Layers
  class DuplicateDetection < Base
    private

    def evaluate
      record = exact_match || partial_match
      return completed([], {}) unless record

      finding = record == exact_match ? :exact_duplicate : :possible_duplicate
      completed([finding], details_for(record))
    end

    def records
      lead.account.crm_records
    end

    def exact_match
      @exact_match ||= records.find_by(phone: lead.phone, email: lead.email)
    end

    def partial_match
      records.where(phone: lead.phone).or(records.where(email: lead.email)).order(crm_created_at: :desc).first
    end

    def details_for(record)
      {
        "crm_id" => record.external_id,
        "matched_on" => %w[phone email].select { |field| record[field] == lead[field] },
        "crm_created_at" => record.crm_created_at&.iso8601,
        "hours_apart" => record.crm_created_at && ((lead.captured_at - record.crm_created_at).abs / 1.hour).round(1)
      }
    end
  end
end
