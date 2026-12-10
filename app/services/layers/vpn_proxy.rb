module Layers
  class VpnProxy < Base
    private

    def evaluate
      completed([
        (:tor if payload["is_tor"]),
        (:proxy if payload["is_proxy"]),
        (:vpn if payload["is_vpn"]),
        (:datacenter_ip if payload["is_datacenter"]),
        (:ip_switch if ip_switched?)
      ])
    end

    def ip_switched?
      !payload["site_visit_ip_matches_submit_ip"] || (lead.visit.present? && lead.visit.ip_address != lead.ip_address)
    end
  end
end
