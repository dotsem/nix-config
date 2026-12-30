{ hosts, lib, ... }:
let
  # LAN hosts the agents may reach; everything else private is rejected
  allowed = [
    { ip = hosts.greasy-grove.ip; tcpPorts = [ 80 7745 8080 ]; }
  ];

  allowRules = lib.concatMapStringsSep "\n" (
    h: "ip daddr ${h.ip} tcp dport { ${lib.concatMapStringsSep ", " toString h.tcpPorts} } accept"
  ) allowed;
in
{
  # ipv6 off: blocking v6 ULA/link-local without breaking neighbour discovery isn't worth it here
  networking.enableIPv6 = false;
  networking.nftables.enable = true;

  # Egress-only guard. Replies to inbound ssh/t3code are covered by the ct rule;
  # tailnet (100.64/10) is blocked so agents can't pivot to other tailnet nodes.
  networking.nftables.tables.agent-egress = {
    family = "inet";
    content = ''
      chain output {
        type filter hook output priority filter; policy accept;
        oifname "lo" accept
        ct state established,related accept
        ${allowRules}
        ip daddr { 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16, 100.64.0.0/10, 169.254.0.0/16 } reject
      }
    '';
  };
}
