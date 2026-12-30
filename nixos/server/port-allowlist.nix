{ config, lib, ... }:
let
  cfg = config.custom.server.portAllowlist;
  chain = port: "allow-${port}";
  jump = port: "PREROUTING -p tcp --dport ${port} -m addrtype --dst-type LOCAL -j ${chain port}";

  remove = cmd: port: ''
    ${cmd} -t mangle -D ${jump port} 2>/dev/null || true
    ${cmd} -t mangle -F ${chain port} 2>/dev/null || true
    ${cmd} -t mangle -X ${chain port} 2>/dev/null || true
  '';

  add = cmd: port: sources: ''
    ${remove cmd port}
    ${cmd} -t mangle -N ${chain port}
    ${lib.concatMapStringsSep "\n" (i: "${cmd} -t mangle -A ${chain port} -i ${i} -j RETURN") [ "lo" "docker0" "br-+" ]}
    ${lib.concatMapStringsSep "\n" (ip: "${cmd} -t mangle -A ${chain port} -s ${ip} -j RETURN") sources}
    ${cmd} -t mangle -A ${chain port} -j DROP
    ${cmd} -t mangle -A ${jump port}
  '';

  ipv6 = lib.optionalString config.networking.enableIPv6;
in
{
  options.custom.server.portAllowlist = lib.mkOption {
    type = lib.types.attrsOf (lib.types.listOf lib.types.str);
    default = { };
    example = { "3100" = [ "192.168.10.101" ]; };
    description = ''
      IPv4 sources that may reach a TCP port, everyone else is dropped (IPv6 entirely).
      This only narrows access: the port still has to be opened in allowedTCPPorts.
    '';
  };

  # Docker DNATs published ports before the INPUT chain, so allowedTCPPorts never sees them.
  # mangle PREROUTING runs before that DNAT and also covers ports that aren't published by docker.
  config.networking.firewall = lib.mkIf (cfg != { }) {
    extraCommands = lib.concatStrings (
      lib.mapAttrsToList (port: sources: add "iptables" port sources + ipv6 (add "ip6tables" port [ ])) cfg
    );
    extraStopCommands = lib.concatMapStrings (
      port: remove "iptables" port + ipv6 (remove "ip6tables" port)
    ) (lib.attrNames cfg);
  };
}
