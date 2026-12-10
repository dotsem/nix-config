# Single source of truth for public upstream DNS.
{
  resolvers = [ "9.9.9.9" "149.112.112.112" ];
  doh = [ "https://dns.quad9.net/dns-query" ];
}
