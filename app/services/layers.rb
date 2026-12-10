module Layers
  class ProviderUnavailable < StandardError; end

  REGISTRY = {
    "vpn_proxy" => "Layers::VpnProxy",
    "anura" => "Layers::Anura",
    "trustedform" => "Layers::Trustedform",
    "blacklist_alliance" => "Layers::BlacklistAlliance",
    "dnc" => "Layers::Dnc",
    "phone_validation" => "Layers::PhoneValidation",
    "email_validation" => "Layers::EmailValidation",
    "enrichment" => "Layers::Enrichment",
    "duplicate_detection" => "Layers::DuplicateDetection",
    "voice" => "Layers::Voice"
  }.freeze

  NAMES = REGISTRY.keys.freeze

  def self.for(name)
    REGISTRY.fetch(name.to_s) { raise ArgumentError, "unknown layer #{name}" }.constantize
  end

  def self.name_of(klass)
    REGISTRY.key(klass.name) or raise ArgumentError, "#{klass} is not a registered layer"
  end
end
