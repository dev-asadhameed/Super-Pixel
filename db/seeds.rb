def mock(path)
  without_notes(JSON.parse(Rails.root.join("mock-data", path).read))
end

def without_notes(value)
  case value
  when Hash then value.reject { |key, _| key.start_with?("_") }.transform_values { |nested| without_notes(nested) }
  when Array then value.map { |nested| without_notes(nested) }
  else value
  end
end

LEAD_FIELDS = %w[
  first_name last_name email phone ip_address user_agent
  landing_page_url campaign trusted_form_cert_url form_dwell_ms captured_at
].freeze

ActiveRecord::Base.transaction do
  mock("accounts.json")["accounts"].each do |data|
    Account.find_or_initialize_by(slug: data["account_id"]).update!(
      name: data["company_name"],
      plan: data["plan"],
      status: data["status"],
      monthly_credit_allowance: data["monthly_credit_allowance"],
      credits_remaining: data["credits_remaining"],
      avg_daily_burn: data["avg_daily_burn"],
      cycle_start: data["cycle_start"],
      cycle_end: data["cycle_end"],
      enabled_modules: data["enabled_modules"],
      billing_contact: data["billing_contact"]
    )
  end

  accounts = Account.all.index_by(&:slug)

  mock("users.json")["users"].each do |data|
    User.find_or_initialize_by(email_address: data["email"]).update!(
      name: data["name"],
      role: data["role"],
      account: accounts[data["account_id"]],
      password: data["placeholder_password"]
    )
  end

  leads = mock("leads.json")["leads"]

  leads.uniq { |data| data["pixel_id"] }.each do |data|
    account = accounts.fetch(data["account_id"])
    host = URI(data["landing_page_url"]).host

    account.pixels.find_or_initialize_by(public_id: data["pixel_id"]).update!(
      name: host,
      allowed_domains: [host],
      enabled_modules: account.enabled_modules
    )
  end

  pixels = Pixel.all.index_by(&:public_id)

  leads.each do |data|
    Lead.find_or_initialize_by(public_id: data["lead_id"]).update!(
      data.slice(*LEAD_FIELDS).merge(
        pixel: pixels.fetch(data["pixel_id"]),
        account: accounts.fetch(data["account_id"]),
        fixture_ref: data["lead_id"]
      )
    )
  end

  mock("buyers_crm.json")["crm_records"].each do |slug, records|
    account = accounts.fetch(slug)

    records.each do |data|
      account.crm_records.find_or_initialize_by(external_id: data["crm_id"]).update!(
        first_name: data["first_name"],
        last_name: data["last_name"],
        email: data["email"],
        phone: data["phone"],
        crm_created_at: data["created_at"]
      )
    end
  end

  Rails.root.glob("mock-data/providers/*.json").each do |file|
    provider = file.basename(".json").to_s

    mock("providers/#{file.basename}")["results"].each do |lead_ref, payload|
      ProviderFixture.find_or_initialize_by(provider: provider, lead_ref: lead_ref).update!(payload: payload)
    end
  end
end
