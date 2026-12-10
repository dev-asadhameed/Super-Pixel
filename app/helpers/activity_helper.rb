module ActivityHelper
  def activity_summary(event)
    data = event.data

    case event.kind
    when "visit_recorded" then "Visit on #{data['page_url']} from #{data['ip_address']}"
    when "lead_received" then "Lead captured by pixel #{data['pixel_id']}"
    when "run_started" then "Verification started: #{data['layers'].size} layers, #{data['credits']} credits reserved"
    when "layer_result" then "#{data['layer'].humanize}: #{data['detail']}"
    when "final_verdict" then "Verdict #{data['verdict']} (score #{data['score']}, #{data['credits']} credits) · #{data['certificate_id']}"
    when "run_halted" then data["reasons"].to_a.first
    else event.kind.humanize
    end
  end
end
