require "test_helper"

class Consensus::SeedScenariosTest < ActiveSupport::TestCase
  SCENARIOS = {
    "L-1001" => [:accept, "clean lead", "All enabled layers passed"],
    "L-1002" => [:reject, "bot traffic", "Bot or automated traffic"],
    "L-1003" => [:review, "anonymizer behind VPN", "Suspicious traffic"],
    "L-1004" => [:reject, "exact CRM duplicate", "Already in the buyer's CRM"],
    "L-1005" => [:reject, "DNC listed litigator", "Do-Not-Call"],
    "L-1006" => [:reject, "DNC listed", "Do-Not-Call"],
    "L-1007" => [:review, "phone providers disagree", "Phone providers disagree"],
    "L-1008" => [:review, "undeliverable email", "Email providers agree it is undeliverable"],
    "L-1009" => [:reject, "fraud farm on VoIP", "Human fraud-farm traffic"],
    "L-1010" => [:reject, "consent mismatch", "Consent certificate does not match"],
    "L-1011" => [:review, "suspected litigator with enrichment disagreement", "Possible TCPA litigator"],
    "L-1012" => [:accept, "soft duplicate", "Possible duplicate"]
  }.freeze

  setup do
    Rails.application.load_seed
  end

  SCENARIOS.each do |lead_id, (verdict, scenario, reason)|
    test "#{lead_id} #{scenario} is #{verdict}" do
      lead = Lead.find_by!(public_id: lead_id)
      decision = Consensus::Engine.call(evaluate(lead), policy: lead.account.consensus_policy)

      assert_equal verdict, decision.verdict
      assert decision.reasons.any? { |text| text.include?(reason) }, "expected a reason containing #{reason.inspect}, got #{decision.reasons.inspect}"
    end
  end

  private

  def evaluate(lead)
    Account::MODULES.map do |name|
      if lead.account.module_enabled?(name)
        Layers.for(name).call(lead)
      else
        Layers::Result.new(layer: name, state: :not_enabled, findings: [], details: {})
      end
    end
  end
end
