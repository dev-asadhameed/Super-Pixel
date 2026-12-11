module Credits
  def self.config
    @config ||= Rails.application.config_for(:credits).freeze
  end

  def self.costs
    @costs ||= config[:module_costs].to_h.stringify_keys.freeze
  end

  def self.cost_of(layers)
    Array(layers).sum { |layer| costs.fetch(layer.to_s) }
  end
end
