{ hosts, ... }:
let
  dns = import ../../lib/dns.nix;
in
{
  networking.nameservers = [
    hosts.adguard-home.ip
    hosts.adguard-home-zp.ip
    (builtins.head dns.resolvers)
  ];
}
