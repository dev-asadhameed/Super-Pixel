module Credits
  def self.costs
    Rails.application.config_for(:credits)[:module_costs].to_h.stringify_keys
  end

  def self.cost_of(layers)
    prices = costs
    Array(layers).sum { |layer| prices.fetch(layer.to_s) }
  end
end
