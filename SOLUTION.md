# Super Pixel — Solution

A Rails 8 app that ingests leads from an embeddable pixel, runs them through the
enabled detection layers in background jobs, combines the results into a
consensus verdict, charges credits per layer, issues a tamper-evident consent
certificate, and streams every step back to the landing page over SSE.

## Running it

Requirements: Ruby 3.3, PostgreSQL 14+.

```bash
bin/setup            # bundle, create + migrate + seed the database, start the server
# or step by step
bundle install
bin/rails db:setup   # loads mock-data/ and verifies the 12 seed leads
bin/rails server
bin/rails test       # 79 tests
```

| What | URL |
|---|---|
| Sign in | http://localhost:3000 |
| Live demo landing pages | http://localhost:3000/demo |
| Public certificate check | http://localhost:3000/verify/:certificate_id |

Seeded users (local only; passwords come from `mock-data/users.json`):

| Role | Email | Password |
|---|---|---|
| super_admin | admin@catchingconsent.example | ChangeMe!superadmin |
| account_admin (Medicare Edge) | priya@medicareedge.example | ChangeMe!me1 |
| member (Medicare Edge) | tom@medicareedge.example | ChangeMe!me2 |
| account_admin (SolarPro) | dana@solarpro.example | ChangeMe!sp1 |
| account_admin (AutoInsure) | chris@autoinsure.example | ChangeMe!ai1 |

**Demo walkthrough:** open `/demo`, pick a pixel, fill the form and submit. The
panel shows each layer as its job finishes, then the verdict, score, reasons
and certificate id. Use the phone or email of a seed lead (listed on the page)
to replay that scenario, or untick consent to see a consent failure. After a
submit the button stays locked until the verdict arrives; editing a field after
that starts a fresh pixel session so the next submit is a new lead with fresh
checks, no reload needed. Submitting the same person again is caught by the
duplicate layer. Then sign
in as that account to see the lead in the CRM, its breakdown, timeline and
certificate. The super-admin overview flags AutoInsure as critical.

## Data model

```mermaid
erDiagram
  accounts ||--o{ users : has
  accounts ||--o{ pixels : owns
  accounts ||--o{ leads : owns
  accounts ||--o{ crm_records : "buyer CRM"
  accounts ||--o{ credit_ledger_entries : ledger
  accounts ||--o{ certificates : issued
  accounts ||--o{ activity_events : timeline
  pixels ||--o{ visits : "site-visit beacons"
  pixels ||--o{ leads : captures
  visits ||--o| leads : "submitted as"
  leads ||--o{ verification_runs : "checked by"
  verification_runs ||--|{ layer_results : "one row per layer"
  verification_runs ||--o| certificates : issues
  verification_runs ||--o{ credit_ledger_entries : "reserve / refund"
```

- **Account**: tenant (buyer). Plan, status, credit balance, `enabled_modules`, and `consensus_overrides`.
- **User**: belongs to an account, except `super_admin`, which must have no account.
- **Pixel**: `px_xxxxxx` public id, allowed domains, enabled layers. These must be a subset of the account's plan.
- **Visit**: the `/visit` beacon. Holds the session id and the IP seen on page load.
- **Lead**: always has the pixel's account. `fixture_ref` says which mock provider responses to replay.
- **VerificationRun**: one check of one lead. Holds status, verdict, score, reasons and credits charged. A lead can have many runs.
- **LayerResult**: one row per layer per run. Holds state, outcome, points, reason, findings and the raw provider evidence.
- **Certificate**: immutable snapshot of a completed run. Holds the digest, signature and previous digest.
- **CreditLedgerEntry**: every credit movement, with the balance after it.
- **ActivityEvent**: what the pixel and engine did. Feeds the SSE stream and the timelines.
- **ProviderFixture / CrmRecord**: the mock vendor data and the buyer's existing CRM.

Code layout: `Layers::REGISTRY` names the ten layers and maps each to its evaluator in
`app/services/layers/*`. `Consensus::LayerAssessment` scores one layer, `Consensus::Engine`
turns the assessments into a verdict, `Consensus::Policy` holds the rules. `Verification`
orchestrates a run (reserve credits, create layer rows, enqueue `LayerCheckJob`, finalize,
issue the certificate, log activity), so `VerificationRun` stays a plain record.
`LeadIngestion`, `LeadFilter`, `Page` (50 rows per page for leads, pixels, activity and the ledger),
`CertificatePayload` and `AccountHealth` are the other services.
Controllers stay thin. Authorization lives in the `Authentication` and `Authorization`
concerns; account-scoped controllers inherit from `TenantController`.

## Consensus engine

Layers report **findings** (`:vpn`, `:litigator`, `:phone_disagreement`…). The
policy decides what each finding is worth. The layers do not decide. The engine
then works in three steps:

1. **Hard stops.** Any finding the policy marks `hard_stop` makes the lead REJECT.
2. **One layer, one vote.** A completed layer contributes the points of its *strongest*
   finding. VPN + datacenter + IP switch is one voice saying "masked IP", so it counts
   once (25), not three times (60).
3. **Thresholds.** The votes are summed. `>= 60` is REJECT, `>= 30` is REVIEW, below that ACCEPT.
   An errored layer floors the verdict at REVIEW.

**My numbers, not the brief's.** The brief asks for a consensus verdict and for
buyers to be able to tune it, but gives no weights or cut-offs. The point values
(VPN 25, Anura suspect 30, fraud farm 45, undeliverable email 35…), the two
thresholds (30 review, 60 reject), "one layer, one vote" and the fail-closed
default are all my choices. I set them so that each of the 12 seed scenarios
lands where its description says it should, then kept them as data so a buyer
can disagree.

Every verdict carries ordered reasons: hard stops first, then weighted flags with their points, then unavailable layers.

Defaults live in `config/consensus.yml`. Finding descriptions live in `config/locales/en.yml`.

Result on the 12 seed leads. Each lead is checked with **its account's** layers only:

| Lead | Verdict | Why |
|---|---|---|
| L-1001 | ACCEPT | all layers passed |
| L-1002 | REJECT | Anura `bad` (bot) — plus phone, email, VPN, enrichment all flag it |
| L-1003 | REVIEW (30) | Anura suspect. Medicare Edge doesn't buy VPN detection, yet Anura still catches the anonymizer |
| L-1004 | REJECT | exact duplicate in Medicare Edge's CRM |
| L-1005 | REJECT | DNC. AutoInsure doesn't buy Blacklist Alliance, so the litigator hit is never seen; DNC still stops it |
| L-1006 | REJECT | DNC |
| L-1007 | REVIEW (55) | Anura suspect (30) + phone providers disagree (25) |
| L-1008 | REVIEW (35) | both email providers say undeliverable |
| L-1009 | REJECT (60) | fraud-farm traffic (45) + VoIP (15). Voice/VPN aren't on AutoInsure's plan |
| L-1010 | REJECT | TrustedForm mismatch + expired |
| L-1011 | REVIEW (50) | suspected litigator (30) + enrichment disagreement (20) |
| L-1012 | ACCEPT (20) | possible duplicate (same phone, different email) is flagged, not rejected |

`expected_verdict` is never imported. `test/services/consensus/seed_scenarios_test.rb`
checks the engine against these scenarios.

## Multi-tenancy and authorization

- `current_account` always comes from the signed-in user. Account ids never come from params.
- Every tenant query goes through it (`current_account.leads.find_by!(public_id:)`), so another account's id returns **404**.
- Pixel ingestion takes the account from the pixel record. An `account_id` in the payload is ignored. A lead whose pixel belongs to another account fails validation.
- Roles use `allow_roles` in the controllers:
  - `member`: read only
  - `account_admin`: also pixels and policy
  - `super_admin`: only the `/admin` namespace
- Sessions are database records: they expire after 12 idle hours or 14 days, stale ones are cleared on sign-in, and the cookie is `httponly` + `SameSite=Lax`.
- Tests prove that account A cannot reach account B's leads, pixels, certificates, activity or CRM duplicates by any route.

Pixel API hardening:

- CORS headers are only returned to an origin that some active pixel allows, and the lead endpoints additionally require the origin to match that pixel's domains.
- `APP_HOSTS` and `TRUSTED_PROXIES` configure host authorization and the proxies whose `X-Forwarded-For` is trusted, so a client cannot spoof the IP used for rate limits and evidence.
- Session ids, URLs and form fields have length limits; `form_dwell_ms` must be a non-negative integer; the certificate verifier only accepts a JSON object up to 1 MB.

## Credits

- **Unit:** each enabled layer has its price from `accounts.json` (`config/credits.yml`). A fuller stack costs more, which matches how the vendors bill.
- **When:** the full run cost is reserved up front, with a row lock on the account.
  - If the account can't cover it, or is suspended, the run is `halted`: no layer runs, nothing is charged, and the lead shows as Halted.
  - So an account can never hit zero in the middle of a run.
- **Refunds:** layers that were not applicable (no voice sample) or errored are refunded when the run finishes.
- **Ledger:** every reservation and refund is recorded with the balance after it. The ledger always sums to the balance, and a test checks this.
- **Past due:** the account keeps working while it has credit, but it is flagged. Only `suspended` blocks.

## Real-time transport

**SSE** (`GET /api/pixel/leads/:id/activity?token=…`).

- **Why:** data only flows server → browser, `EventSource` reconnects by itself, and `Last-Event-ID` resumes without duplicates. It needs no Redis, ActionCable or extra gem.
- **How:** jobs write `activity_events`. The stream sends new rows every 250 ms and closes after the final verdict, or after 60 s, in which case the browser reconnects.
- **Access:** the stream needs a signed token that is only returned to the pixel that submitted the lead (30 minute expiry), and is rate limited to 30 opens per minute per IP.
- **Trade-offs:**
  - Each open stream holds a Puma thread.
  - Delivery is DB polling, not push.
  - At scale I would move to Postgres `LISTEN/NOTIFY` or Redis pub/sub behind ActionCable.

## Design questions

1. **Models.** See the data model. A verification run is its own record. Layer results, the verdict, credits and the certificate hang off the run, not the lead, so a lead can be re-checked without losing history.
2. **Three layer states.** There is a `layer_results` row for every layer on every run, with `state` in `not_enabled | not_applicable | completed | errored` (plus `pending` while running).
   - `not_enabled` rows are created at launch from the pixel's and plan's modules.
   - `not_applicable` comes from the layer itself (no voice sample).
   - `outcome` (`pass | soft_flag | hard_stop`) is only allowed when `completed`, and a validation enforces this.
   - Certificates and the UI show the three states separately.
3. **Hard stops vs signals.**
   - **Hard stops:** confirmed litigator, DNC (national or internal), missing/mismatched/expired consent, exact CRM duplicate, reused or synthetic voice, Anura `bad`. Each one alone means the buyer can't legally or profitably call the lead.
   - **Weighted signals:** VPN/proxy, Anura suspect or fraud farm, provider disagreements, VoIP, suspected litigator, enrichment gaps, soft duplicate. Each is an opinion and needs agreement from other layers.
4. **N results to a verdict.** Hard stop → REJECT. Otherwise sum each layer's strongest finding's points, then apply thresholds 30 and 60. Reasons are listed in that same order.
5. **Unavailable layers.**
   - A job retries 3 times, then the layer is `errored`. Its credit is refunded and the lead goes to **REVIEW**, never a silent ACCEPT.
   - So the default is fail-closed to a human, not to a reject.
   - A hard stop from another layer still wins.
   - A buyer can set `on_layer_error: ignore` to fail open.
6. **Tuning.** Policy is **data**: platform defaults in `config/consensus.yml` and per-account overrides in `accounts.consensus_overrides`. An account admin edits them at `/policy/edit`, for example making `suspected_litigator` a hard stop. Overrides are validated, and the policy in force is copied into every certificate.
   The policy page itself (review threshold, reject threshold, what to do when a layer errors, and a value per finding) is my design of what "tunable" should mean; the brief does not prescribe a UI.
7. **Isolation at the query layer.** See Multi-tenancy. Nothing loads a tenant record except through `current_account` or a pixel.
8. **super_admin.**
   - A super admin has no account (enforced by validation), so tenant controllers have nothing to scope and return 403.
   - Their power exists only in `Admin::` controllers, which are the only place that query across accounts.
   - There is no impersonation.
9. **When credits are consumed.** Per layer, reserved per run, refunded for layers that produced nothing. Buyers pay for the checks they bought and actually received.
10. **Zero credits.** It can't happen mid-run, because the full run is reserved first. A lead that arrives without enough credit is stored, marked Halted, and streamed as `HALTED`. The super-admin dashboard shows each account with:
    - credits used and remaining
    - burn per day: the higher of the billing baseline and the last 7 days of ledger usage
    - days left
    - **warning** under 3 days or when past due
    - **critical** under 1 day or when one full check is no longer affordable
11. **Certificate.**
    - **What's in it:**
      - lead data, IP, user agent and page
      - the visit (session and site-visit IP)
      - the TrustedForm cert URL and its verification evidence
      - every layer's state, findings and raw provider response
      - verdict, score and reasons
      - the policy in force
      - credits charged
    - **Tamper evidence:**
      - SHA-256 over canonical (key-sorted) JSON
      - an HMAC signature with an app-held key
      - each certificate stores the previous certificate's digest, so deleting or editing one breaks the chain
    - **Immutability:** records are read-only once saved.
    - **Verifying:** `/verify/:id` shows validity with no personal data, and `POST /verify` checks a buyer's downloaded copy against the registry.
12. **Jobs.** Background jobs, one per layer, running in parallel. Real vendors are slow and fail independently, so total latency is the slowest layer, not the sum, and one failure doesn't block the rest. The last job finalizes under a row lock. The ingestion endpoint answers in milliseconds.
13. **Transport.** SSE — see above. I gave up bidirectional messaging, and I accept a thread per open stream plus DB polling.
14. **Next week / biggest risk.**
    - **First thing I'd build:** a signed session token issued by `/visit` and required by `/leads`. Today the Origin check stops casual embedding, but a scripted client can forge it. Visit-first, one-lead-per-session and rate limits limit the damage, but they aren't authentication.
    - **Biggest risk:** the mock replay hides real vendor behaviour (timeouts, partial data, rate limits), and SSE's thread-per-connection model won't hold under real traffic.

## What is stubbed

- **Vendors:**
  - Every layer reads `provider_fixtures`, which is seeded from `mock-data/providers`.
  - A live lead whose phone or email matches a seed lead replays that lead's responses. Any other lead replays the clean L-1001.
  - For replayed TrustedForm results the page URL is rewritten to the live page, so the page check compares the right page.
  - In development, providers sleep 0.3–1.2 s so streaming is visible.
- **TrustedForm on the demo page:** ticking consent creates a stub cert URL (a real page would carry `xxTrustedFormCertUrl`, which is also accepted). Leaving it unticked means no consent.
- **Duplicate detection** is real. It searches the account's CRM records and the leads the account already captured, whatever their verdict.
- **VPN check:** the visit-IP vs submit-IP comparison is real, on top of the fixture.
- **Not built:** password reset, user management, billing, cycle rollover and top-ups.
- **Demo setup:** seed pixels also allow `localhost` so the demo pages work. The landing pages (`/demo/:pixel_id`) are public like any landing page; the index that lists pixels needs a sign-in, and the "try a scenario" sample leads only show to signed-in users.

## Known gaps

- **Data note:** CRM record AI-55019 is dated after L-1012 was captured (the note says three hours before). I report the gap in both directions, and the soft duplicate is not weighted by recency.
- Certificates are immutable at the application level (read-only records plus the hash chain). There is no database trigger or external anchoring yet.
- Rate limits use `Rails.cache`, which is memory in development.
- `examples/` is left as it was shipped. The working pixel is `public/super-pixel.js`, and the working page is `/demo/:pixel_id`.
