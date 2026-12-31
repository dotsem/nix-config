# Single source of truth for public upstream DNS.
{
  resolvers = [ "9.9.9.9" "149.112.112.112" ];
  doh = [ "https://dns.quad9.net/dns-query" ];
  fallback = {
    resolvers = [ "86.54.11.1" "86.54.11.201" ];
    doh = [ "https://protective.joindns4.eu/dns-query" ];
  };
}
