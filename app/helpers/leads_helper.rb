module LeadsHelper
  LAYER_TONES = { "pass" => "accept", "warn" => "review", "fail" => "reject" }.freeze

  def run_badge(run)
    if run.nil? then badge("Unverified", :muted)
    elsif run.halted? then badge("Halted", :muted)
    elsif run.completed? then badge(run.verdict.upcase, run.verdict)
    else badge("Running", :muted)
    end
  end

  def layer_badge(layer_result)
    badge(layer_result.badge, LAYER_TONES[layer_result.badge])
  end
end
