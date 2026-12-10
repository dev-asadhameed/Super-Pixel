module LeadsHelper
  def run_badge(run)
    label, tone =
      if run.nil? then ["Unverified", "muted"]
      elsif run.halted? then ["Halted", "muted"]
      elsif run.completed? then [run.verdict.upcase, run.verdict]
      else ["Running", "muted"]
      end

    tag.span(label, class: "badge badge-#{tone}")
  end

  def layer_badge(layer_result)
    tone = { "pass" => "accept", "warn" => "review", "fail" => "reject" }.fetch(layer_result.badge, "muted")
    tag.span(layer_result.badge, class: "badge badge-#{tone}")
  end
end
