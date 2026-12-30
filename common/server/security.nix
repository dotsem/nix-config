{
  config,
  pkgs,
  lib,
  ...
}:
{
  # SSH Hardening
  services.openssh.settings = {
    PasswordAuthentication = false;
    KbdInteractiveAuthentication = false;
    PermitRootLogin = lib.mkForce "prohibit-password";
  };

  # Modern collaborative brute-force protection (disabled until LAPI credentials & bouncers are configured)
  services.crowdsec = lib.mkIf (!config.boot.isContainer) {
    enable = false;
    autoUpdateService = false;
    openFirewall = true;
    localConfig.acquisitions = [
      {
        source = "journalctl";
        journalctl_filter = [ "_SYSTEMD_UNIT=sshd.service" ];
        labels.type = "syslog";
      }
    ];
    hub = {
      collections = [
        "crowdsecurity/linux"
        "crowdsecurity/sshd"
        "crowdsecurity/nginx"
        "crowdsecurity/whitelist-good-actors"
      ];
    };
  };

  # Firewall bouncer for CrowdSec (disabled in containers)
  # services.crowdsec-firewall-bouncer = {
  #   enable = lib.mkIf (!config.boot.isContainer) true;
  #   # manually register later with 'cscli bouncers add'
  #   registerBouncer.enable = false;
  # };

  # Fail2Ban as a safety net (disabled in containers)
  services.fail2ban = {
    enable = lib.mkIf (!config.boot.isContainer) true;
    maxretry = 6;
    ignoreIP = [
      "127.0.0.1/8"
      "10.0.0.0/8"
      "172.16.0.0/12"
      "192.168.0.0/16"
    ];
  };

  # System Auditing (disabled in containers as they lack kernel access)
  security.auditd.enable = lib.mkIf (!config.boot.isContainer) true;
  # alloy (DynamicUser) reads the log through this group, see monitoring.nix
  security.auditd.settings.log_group = lib.mkIf (!config.boot.isContainer) "adm";
  security.audit = lib.mkIf (!config.boot.isContainer) {
    enable = true;
    rules = [
      "-w /etc/passwd -p wa -k passwd_changes"
      "-w /etc/shadow -p wa -k shadow_changes"
      "-w /etc/sudoers -p wa -k sudoers_changes"
      # reads are noisy for pam helpers, so alerts exclude them by exe (see grafana audit.yml)
      "-w /etc/shadow -p r -k shadow_read"
      # doubles as the sops age key (sops.age.sshKeyPaths)
      "-w /etc/ssh/ssh_host_ed25519_key -p r -k ssh_key_read"
    ];
  };

  # Security analysis tools
  environment.systemPackages = with pkgs; [
    lynis
    clamav
  ];
}
