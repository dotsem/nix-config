# Single source of truth for all static machine IPs.
# Machines without fixed IPs are not listed here.
{
  # proxmox hosts
  reboot-van = { ip = "192.168.10.10"; domain = "reboot-van.home"; prefixLength = 24; gateway = "192.168.10.1"; }; # ch-ignore
  supply-drop  = { ip = "192.168.10.11"; domain = "supply-drop.home"; prefixLength = 24; gateway = "192.168.10.1"; }; # ch-ignore
  zero-point = { ip = "192.168.10.12"; domain = "zero-point.home"; prefixLength = 24; gateway = "192.168.10.1"; }; # ch-ignore
  
  # vms & lxc'
  flush-factory = { ip = "192.168.10.1"; domain = "flush-factory.home"; }; # is router lol # ch-ignore
  adguard-home = { ip = "192.168.10.100"; domain = "adguard-home.home"; prefixLength = 24; gateway = "192.168.10.1"; };
  adguard-home-zp = { ip = "192.168.10.150"; domain = "adguard-home-zp.home"; prefixLength = 24; gateway = "192.168.10.1"; };

  lobby        = { ip = "192.168.10.101"; domain = "lobby.home"; prefixLength = 24; gateway = "192.168.10.1"; };
  retail-row   = { ip = "192.168.10.102"; domain = "retail-row.home"; prefixLength = 24; gateway = "192.168.10.1"; };
  lonely-lodge = { ip = "192.168.10.103"; domain = "lonely-lodge.home"; prefixLength = 24; gateway = "192.168.10.1"; };
  battle-bus   = { ip = "192.168.10.104"; domain = "battle-bus.home"; prefixLength = 24; gateway = "192.168.10.1"; };
  battle-bus-sd = { ip = "192.168.10.154"; domain = "battle-bus-sd.home"; prefixLength = 24; gateway = "192.168.10.1"; };
  greasy-grove = { ip = "192.168.10.105"; domain = "greasy-grove.home"; prefixLength = 24; gateway = "192.168.10.1"; };
  risky-reels  = { ip = "192.168.10.106"; domain = "risky-reels.home"; prefixLength = 24; gateway = "192.168.10.1"; };
  salty-springs = { ip = "192.168.10.107"; domain = "salty-springs.home"; prefixLength = 24; gateway = "192.168.10.1"; };
  the-vault    = { ip = "192.168.10.109"; domain = "the-vault.home"; prefixLength = 24; gateway = "192.168.10.1"; };
  tailscale    = { ip = "192.168.10.110"; domain = "tailscale.home"; prefixLength = 24; gateway = "192.168.10.1"; };
  tilted-towers = { ip = "192.168.10.112"; domain = "tilted-towers.home"; prefixLength = 24; gateway = "192.168.10.1"; };

  # network hardware
  netgear-switch = { ip = "192.168.0.9"; }; # ch-ignore

  # other
  nasapc = { ip = "192.168.10.20"; }; # ch-ignore
}
