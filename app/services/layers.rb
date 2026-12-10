module Layers
  class ProviderUnavailable < StandardError; end

  def self.for(name)
    raise ArgumentError, "unknown layer #{name}" unless Account::MODULES.include?(name.to_s)

    const_get(name.to_s.camelize)
  end
end
