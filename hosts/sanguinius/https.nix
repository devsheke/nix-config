{ lib, ... }: {
  services.avahi = {
    enable = true;
    nssmdns4 = true;

    settings.server = {
      use-ipv4 = true;
      use-ipv6 = false;
      allow-interfaces = [ "wlp0s20f3" ];
    };

    openFirewall = true;

    settings.publish = {
      "disable-publishing" = false;
      publish-addresses = true;
      publish-workstation = true;
    };

  };

  networking.hosts."127.0.0.1" = [
    "sanguinius.local"
  ];

  # Make the static mapping take precedence over mDNS.
  system.nssDatabases.hosts = lib.mkForce [
    "files"
    "mymachines"
    "myhostname"
    "mdns4_minimal [NOTFOUND=return]"
    "dns"
  ];

  networking.firewall.allowedTCPPorts = [
    5432
    5173
    5174
    5175
    5176
    5177
    5178
    9000
    9001
    8080
  ];
}
