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

lead_fields = %w[
  first_name last_name email phone ip_address user_agent
  landing_page_url campaign trusted_form_cert_url form_dwell_ms captured_at
]

ActiveRecord::Base.transaction do
  mock("accounts.json")["accounts"].each do |data|
    account = Account.find_or_initialize_by(slug: data["account_id"])
    opening = account.new_record?

    account.update!(
      name: data["company_name"],
      plan: data["plan"],
      status: data["status"],
      monthly_credit_allowance: data["monthly_credit_allowance"],
      avg_daily_burn: data["avg_daily_burn"],
      cycle_start: data["cycle_start"],
      cycle_end: data["cycle_end"],
      enabled_modules: data["enabled_modules"],
      billing_contact: data["billing_contact"]
    )

    next unless opening

    account.update!(credits_remaining: data["credits_remaining"])
    account.credit_ledger_entries.create!(
      kind: :allowance,
      amount: data["credits_remaining"],
      balance_after: data["credits_remaining"],
      description: "Opening balance (#{data['credits_used_this_cycle']} of #{data['monthly_credit_allowance']} used this cycle)"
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
      allowed_domains: [host, "localhost", "127.0.0.1"],
      enabled_modules: account.enabled_modules
    )
  end

  pixels = Pixel.all.index_by(&:public_id)

  leads.each do |data|
    Lead.find_or_initialize_by(public_id: data["lead_id"]).update!(
      data.slice(*lead_fields).merge(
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

unless Rails.env.test?
  ActiveJob::Base.queue_adapter = :inline
  Rails.configuration.x.provider_latency = nil

  Lead.where("leads.fixture_ref = leads.public_id").where.missing(:verification_runs).order(:public_id).each do |lead|
    Verification.launch(lead)
  end
end
