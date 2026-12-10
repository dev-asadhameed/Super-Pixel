# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2026_12_10_131537) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "accounts", force: :cascade do |t|
    t.string "slug", null: false
    t.string "name", null: false
    t.string "plan", null: false
    t.string "status", default: "active", null: false
    t.integer "monthly_credit_allowance", default: 0, null: false
    t.integer "credits_remaining", default: 0, null: false
    t.integer "avg_daily_burn", default: 0, null: false
    t.date "cycle_start"
    t.date "cycle_end"
    t.string "enabled_modules", default: [], null: false, array: true
    t.string "billing_contact"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "consensus_overrides", default: {}, null: false
    t.index ["slug"], name: "index_accounts_on_slug", unique: true
  end

  create_table "activity_events", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "lead_id"
    t.string "kind", null: false
    t.jsonb "data", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "created_at"], name: "index_activity_events_on_account_id_and_created_at"
    t.index ["account_id"], name: "index_activity_events_on_account_id"
    t.index ["lead_id", "id"], name: "index_activity_events_on_lead_id_and_id"
  end

  create_table "certificates", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "lead_id", null: false
    t.bigint "verification_run_id", null: false
    t.string "public_id", null: false
    t.jsonb "payload", null: false
    t.string "digest", null: false
    t.string "signature", null: false
    t.string "previous_digest"
    t.datetime "issued_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_certificates_on_account_id"
    t.index ["digest"], name: "index_certificates_on_digest", unique: true
    t.index ["lead_id"], name: "index_certificates_on_lead_id"
    t.index ["public_id"], name: "index_certificates_on_public_id", unique: true
    t.index ["verification_run_id"], name: "index_certificates_on_verification_run_id", unique: true
  end

  create_table "credit_ledger_entries", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "verification_run_id"
    t.string "kind", null: false
    t.integer "amount", null: false
    t.integer "balance_after", null: false
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "created_at"], name: "index_credit_ledger_entries_on_account_id_and_created_at"
    t.index ["account_id"], name: "index_credit_ledger_entries_on_account_id"
    t.index ["verification_run_id"], name: "index_credit_ledger_entries_on_verification_run_id"
  end

  create_table "crm_records", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "external_id", null: false
    t.string "first_name"
    t.string "last_name"
    t.string "email"
    t.string "phone"
    t.datetime "crm_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "email"], name: "index_crm_records_on_account_id_and_email"
    t.index ["account_id", "external_id"], name: "index_crm_records_on_account_id_and_external_id", unique: true
    t.index ["account_id", "phone"], name: "index_crm_records_on_account_id_and_phone"
    t.index ["account_id"], name: "index_crm_records_on_account_id"
  end

  create_table "layer_results", force: :cascade do |t|
    t.bigint "verification_run_id", null: false
    t.string "layer", null: false
    t.string "state", default: "pending", null: false
    t.string "outcome"
    t.integer "points", default: 0, null: false
    t.string "reason"
    t.jsonb "details", default: {}, null: false
    t.integer "credits_charged", default: 0, null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "findings", default: [], null: false, array: true
    t.index ["verification_run_id", "layer"], name: "index_layer_results_on_verification_run_id_and_layer", unique: true
    t.index ["verification_run_id"], name: "index_layer_results_on_verification_run_id"
  end

  create_table "leads", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "pixel_id", null: false
    t.string "public_id", null: false
    t.string "session_id"
    t.string "first_name"
    t.string "last_name"
    t.string "email", null: false
    t.string "phone", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.string "landing_page_url"
    t.string "campaign"
    t.string "trusted_form_cert_url"
    t.integer "form_dwell_ms"
    t.datetime "captured_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "fixture_ref"
    t.bigint "visit_id"
    t.index ["account_id", "captured_at"], name: "index_leads_on_account_id_and_captured_at"
    t.index ["account_id", "email"], name: "index_leads_on_account_id_and_email"
    t.index ["account_id", "phone"], name: "index_leads_on_account_id_and_phone"
    t.index ["account_id"], name: "index_leads_on_account_id"
    t.index ["pixel_id", "session_id"], name: "index_leads_on_pixel_id_and_session_id", unique: true, where: "(session_id IS NOT NULL)"
    t.index ["pixel_id"], name: "index_leads_on_pixel_id"
    t.index ["public_id"], name: "index_leads_on_public_id", unique: true
    t.index ["visit_id"], name: "index_leads_on_visit_id"
  end

  create_table "pixels", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.string "public_id", null: false
    t.string "name", null: false
    t.string "allowed_domains", default: [], null: false, array: true
    t.string "enabled_modules", default: [], null: false, array: true
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_pixels_on_account_id"
    t.index ["public_id"], name: "index_pixels_on_public_id", unique: true
  end

  create_table "provider_fixtures", force: :cascade do |t|
    t.string "provider", null: false
    t.string "lead_ref", null: false
    t.jsonb "payload", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider", "lead_ref"], name: "index_provider_fixtures_on_provider_and_lead_ref", unique: true
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.bigint "account_id"
    t.string "name", null: false
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.string "role", default: "member", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_users_on_account_id"
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  create_table "verification_runs", force: :cascade do |t|
    t.bigint "lead_id", null: false
    t.string "status", default: "queued", null: false
    t.string "verdict"
    t.integer "score"
    t.jsonb "reasons", default: [], null: false
    t.integer "credits_charged", default: 0, null: false
    t.datetime "started_at"
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["lead_id"], name: "index_verification_runs_on_lead_id"
    t.index ["verdict"], name: "index_verification_runs_on_verdict"
  end

  create_table "visits", force: :cascade do |t|
    t.bigint "pixel_id", null: false
    t.string "session_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.string "page_url"
    t.string "referrer"
    t.datetime "started_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["pixel_id", "session_id"], name: "index_visits_on_pixel_id_and_session_id", unique: true
    t.index ["pixel_id"], name: "index_visits_on_pixel_id"
  end

  add_foreign_key "activity_events", "accounts"
  add_foreign_key "activity_events", "leads"
  add_foreign_key "certificates", "accounts"
  add_foreign_key "certificates", "leads"
  add_foreign_key "certificates", "verification_runs"
  add_foreign_key "credit_ledger_entries", "accounts"
  add_foreign_key "credit_ledger_entries", "verification_runs"
  add_foreign_key "crm_records", "accounts"
  add_foreign_key "layer_results", "verification_runs"
  add_foreign_key "leads", "accounts"
  add_foreign_key "leads", "pixels"
  add_foreign_key "leads", "visits"
  add_foreign_key "pixels", "accounts"
  add_foreign_key "sessions", "users"
  add_foreign_key "users", "accounts"
  add_foreign_key "verification_runs", "leads"
  add_foreign_key "visits", "pixels"
end
