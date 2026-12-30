{
  description = "Semdot NixOS Configs";

  nixConfig = {
    extra-substituters = [
      "https://noctalia.cachix.org"
    ];
    extra-trusted-public-keys = [
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.05";

    zen-browser.url = "github:0xc000022070/zen-browser-flake";
    zen-browser.inputs.nixpkgs.follows = "nixpkgs";

    noctalia.url = "github:noctalia-dev/noctalia/cachix";

    noctalia-greeter.url = "github:noctalia-dev/noctalia-greeter";
    noctalia-greeter.inputs.nixpkgs.follows = "nixpkgs";

    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-stable,
      zen-browser,
      noctalia,
      noctalia-greeter,
      disko,
      sops-nix,
      nix-darwin,
      ...
    }@inputs:
    let
      hosts = import ./lib/hosts.nix;

      mkServer = extraModules: nixpkgs-stable.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs hosts; };
        modules = [
          ./common/core
          inputs.sops-nix.nixosModules.sops
        ] ++ extraModules;
      };

      # isolated agent hosts: unstable (t3code/codex), no common/core or common/server
      mkAgentHost = extraModules: nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs hosts; };
        modules = [
          inputs.disko.nixosModules.disko
          inputs.sops-nix.nixosModules.sops
        ] ++ extraModules;
      };
    in
    {
      nixosConfigurations = {
        tilted-towers = mkAgentHost [ ./machines/server/tilted-towers/configuration.nix ];

        nasaPC = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit inputs; };
          modules = [
            ./common/core
            ./common/desktop
            ./common/packages
            inputs.disko.nixosModules.disko
            inputs.sops-nix.nixosModules.sops
            ./machines/desktop/nasaPC/configuration.nix
          ];
        };

        toasterBTW = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit inputs; };
          modules = [
            ./common/core
            ./common/desktop
            ./common/packages
            inputs.disko.nixosModules.disko
            inputs.sops-nix.nixosModules.sops
            ./machines/desktop/toasterBTW/configuration.nix
          ];
        };

        testLaptop = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit inputs; };
          modules = [
            ./common/core
            ./common/desktop
            ./common/packages
            inputs.disko.nixosModules.disko
            inputs.sops-nix.nixosModules.sops
            ./machines/desktop/testLaptop/configuration.nix
          ];
        };

        retail-row = mkServer [
          inputs.disko.nixosModules.disko
          ./common/disko-config.nix
          ./machines/server/retail-row/configuration.nix
          { custom.server.description = "production server"; }
        ];

        salty-springs = mkServer [
          inputs.disko.nixosModules.disko
          ./common/disko-config.nix
          ./machines/server/salty-springs/configuration.nix
          { custom.server.description = "Staging server"; }
        ];

        lonely-lodge = mkServer [
          ./machines/server/lonely-lodge/configuration.nix
          {
            custom.server.description = "logging stack with grafana, loki and prometheus, logs for all nixos machines";
          }
        ];

        adguard-home = mkServer [
          ./machines/server/adguard-home/configuration.nix
          { custom.server.description = "AdGuard Home DNS server"; }
        ];

        adguard-home-zp = mkServer [
          ./machines/server/adguard-home/configuration.nix
          {
            networking.hostName = "adguard-home-zp";
            custom.server.description = "Secondary AdGuard Home DNS server on zeropoint";
          }
        ];

        lobby = mkServer [
          ./machines/server/lobby/configuration.nix
          { custom.server.description = "Homepage gateway dashboard server"; }
        ];

        tailscale = mkServer [
          ./machines/server/tailscale/configuration.nix
          { custom.server.description = "Tailscale Subnet Router & Exit Node LXC"; }
        ];

        battle-bus = mkServer [
          ./machines/server/battle-bus/configuration.nix
          { custom.server.description = "Edge Ingress Gateway with Nginx & Cloudflare Tunnel"; }
        ];

        battle-bus-sd = mkServer [
          ./machines/server/battle-bus/configuration.nix
          {
            networking.hostName = "battle-bus-sd";
            custom.server.description = "Secondary Edge Ingress Gateway on supplydrop";
          }
        ];

        greasy-grove = mkServer [
          ./machines/server/greasy-grove/configuration.nix
          { custom.server.description = "Kitchen, inventory & pantry logistics server (Homebox & KitchenOwl)"; }
        ];

        risky-reels = mkServer [
          ./machines/server/risky-reels/configuration.nix
          { custom.server.description = "Jellyfin media streaming server"; }
        ];

        the-vault = mkServer [
          ./machines/server/the-vault/configuration.nix
          { custom.server.description = "PrivateBin secret sharing"; }
        ];

        lxc-template = mkServer [
          ./machines/server/lxc-template/configuration.nix
          { custom.server.description = "Base Proxmox NixOS LXC Template"; }
        ];
      };

      darwinConfigurations = {
        macNbolognaise = nix-darwin.lib.darwinSystem {
          specialArgs = { inherit inputs; };
          modules = [
            ./common/darwin
            ./machines/darwin/macNbolognaise/configuration.nix
          ];
        };
      };

      packages.x86_64-linux = {
        lxc-template = self.nixosConfigurations.lxc-template.config.system.build.tarball;
      };
    };
}
