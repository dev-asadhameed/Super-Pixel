module AdminHelper
  HEALTH_TONES = { "critical" => "reject", "warning" => "review", "ok" => "accept" }.freeze

  def health_badge(health)
    badge(health.level, HEALTH_TONES.fetch(health.level))
  end
end
