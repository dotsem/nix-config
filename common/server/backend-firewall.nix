{ port }:
{ hosts, lib, ... }:
let
  allowed = map (name: hosts.${name}.ip) [ "lonely-lodge" "battle-bus" "battle-bus-sd" ];
  match = "-i ens18 -m addrtype --dst-type LOCAL -p tcp --dport ${toString port}";
in
{
  # Filter the published port before Docker rewrites the destination and traverses FORWARD.
  networking.firewall.extraCommands = ''
    iptables -t raw -N backend-ingress 2>/dev/null || true
    iptables -t raw -F backend-ingress
    ${lib.concatMapStringsSep "\n" (ip: "iptables -t raw -A backend-ingress -s ${ip} -j RETURN") allowed}
    iptables -t raw -A backend-ingress -j DROP
    iptables -t raw -C PREROUTING ${match} -j backend-ingress 2>/dev/null || iptables -t raw -I PREROUTING ${match} -j backend-ingress
    ip6tables -t raw -C PREROUTING ${match} -j DROP 2>/dev/null || ip6tables -t raw -I PREROUTING ${match} -j DROP
    ${lib.concatMapStringsSep "\n" (ip: "iptables -A nixos-fw -p tcp --dport ${toString port} -s ${ip} -j nixos-fw-accept") allowed}
  '';
  networking.firewall.extraStopCommands = ''
    iptables -t raw -D PREROUTING ${match} -j backend-ingress || true
    iptables -t raw -F backend-ingress || true
    iptables -t raw -X backend-ingress || true
    ip6tables -t raw -D PREROUTING ${match} -j DROP || true
  '';
}
