module Credits
  def self.costs
    @costs ||= Rails.application.config_for(:credits)[:module_costs].to_h.stringify_keys.freeze
  end

  def self.cost_of(layers)
    Array(layers).sum { |layer| costs.fetch(layer.to_s) }
  end
end
