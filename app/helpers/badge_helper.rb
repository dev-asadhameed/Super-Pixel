module BadgeHelper
  TONES = { "accept" => "accept", "review" => "review", "reject" => "reject" }.freeze

  def badge(label, tone)
    tag.span(label, class: "badge badge-#{TONES.fetch(tone.to_s, 'muted')}")
  end
end
