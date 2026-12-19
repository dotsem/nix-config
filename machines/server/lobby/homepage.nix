{
  config,
  pkgs,
  lib,
  hosts,
  ...
}:
{

  sops.secrets.homepage_env = {
    restartUnits = [ "homepage-dashboard.service" ];
  };

  sops.secrets.adguard_widget_env = {
    sopsFile = ./adguard-admin/secrets.yaml;
    restartUnits = [ "homepage-dashboard.service" ];
  };

  # Native Homepage Dashboard Service
  services.homepage-dashboard = {
    enable = true;
    listenPort = 8080;
    allowedHosts = "*";
    environmentFiles = [ config.sops.secrets.homepage_env.path config.sops.secrets.adguard_widget_env.path ];

    settings = {
      title = "Lobby - lab.dotsem.be";
      theme = "dark";
      color = "slate";
      headerStyle = "clean";
      background = "/assets/background.webp";
      cardBlur = "xl";
      favicon = "/assets/favicon.png";
      quicklaunch = {
        searchDescriptions = true;
        hideInternetSearch = false;
        showSearchSuggestions = true;
        provider = "brave";
      };
      maxGroupColumns = 5;
      fullWidth = true;
    };

    widgets = [
      {
        greeting = {
          text_size = "2xl";
          text = "Welcome back, Sem";
        };
      }
      {
        datetime = {
          text_size = "2xl";
          locale = "en-GB";
          format = {
            timeStyle = "short";
            dateStyle = "medium";
            hour12 = false;
          };
        };
      }
    ];

    services = import ./homepage-services.nix { inherit hosts; };

    customCSS = builtins.readFile ./custom.css;
  };
}
