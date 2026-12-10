module AdminHelper
  def health_badge(health)
    tone = { "critical" => "reject", "warning" => "review", "ok" => "accept" }.fetch(health.level)
    tag.span(health.level, class: "badge badge-#{tone}")
  end
end
