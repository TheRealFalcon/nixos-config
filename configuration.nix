# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

# Notes:
# recreate audiobookshelf from scratch as the newer version will fail
#   to work with the old database anyway.
#

# nixos-rebuild switch --flake /etc/nixos#nixos

# TODO:
# networking.hostFiles = [ /etc/nixos/hosts.txt ];
# services.dnsmasq.enable = true;
# services.dnsmasq.alwaysKeepRunning = true;
# services.dnsmasq.servers = [ "8.8.8.8" "8.8.4.4" ];
# services.dnsmasq.extraConfig = "cache-size=500";/

{
  config,
  pkgs,
  lib,
  modulesPath,
  ...
}:

{
  nix = {
    package = pkgs.nix;
    extraOptions = ''
      experimental-features = nix-command flakes
    '';
    settings.download-buffer-size = 524288000;
  };
  system.stateVersion = "24.05"; # Did you read the comment?

  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
  ];

  time.timeZone = "America/Chicago";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  environment.systemPackages = with pkgs; [
    abcde
    bashInteractive
    cddiscid
    cdparanoia
    cook-cli
    coreutils
    fd
    findutils
    git
    # id3  # giving stupid compile errors so just ignore these for now
    # id3v2
    htop
    jq
    jujutsu
    lame
    less
    lsof
    man
    mg
    ncdu
    nix-index
    procps
    python313Packages.eyed3
    shadow
    starship
    strace
    tuckr
    util-linux
    vim
    wavpack
    wget
    zlib-ng
  ];

  boot.loader.grub.enable = true;
  boot.loader.grub.device = "/dev/disk/by-id/ata-KINGSTON_SHFS37A240G_50026B7249098C0C";
  boot.loader.grub.configurationLimit = 20;
  boot.loader.timeout = 2;
  boot.loader.grub.useOSProber = false;

  fileSystems = {
    "/" = {
      device = "/dev/disk/by-uuid/c5bf6e6a-c4c9-4a5c-8395-1e2e390004b6";
      fsType = "ext4";
    };
    "/backup" = {
      device = "/dev/disk/by-uuid/068C27968C277EF5";
      fsType = "ntfs";
    };
    "/stuff" = {
      device = "/dev/disk/by-uuid/3884dbcb-1fc1-4d41-94cb-7f488ece86ef";
      fsType = "ext4";
    };
    "/data" = {
      device = "/dev/disk/by-uuid/736fc740-dcb2-4251-9b7f-0dd09b6f0bcd";
      fsType = "ext4";
    };
  };

  swapDevices = [
    {
      device = "/swapfile";
      size = 4 * 1024; # 4GB
    }
  ];

  networking = {
    useDHCP = false;
    dhcpcd.enable = false;
    # useHostResolvConf = false;
    nftables.enable = true;
    
    # The bridge definition
    bridges."br0".interfaces = [ "enp0s31f6" ];

    # 2. Hardware Pinning & IPv6 Tweaks
    # This replaces the MatchConfig and LinkLocalAddressing from networkd
    # Why the fuck did I do this? I have one interface...
    # localCommands = ''
    #   # Optional: Force the MAC address if the bridge doesn't inherit it correctly
    #   ip link set br0 address 1c:1b:0d:1b:44:c4
    # '';
    
    # Interfaces
    interfaces."enp0s31f6".useDHCP = false;
    interfaces."br0" = {
        useDHCP = false;
        ipv4.addresses = [{
            address = "192.168.1.43";
            prefixLength = 24;
        }];
        ipv6.addresses = [];
    };
    
    # Routing and DNS
    defaultGateway = "192.168.1.1";
    nameservers = [ "8.8.8.8" "4.4.4.4" ];
    
    # Firewall
    firewall = {
      allowPing = true;
      enable = true;
      allowedTCPPorts = [
        # 3080 # remux
        8123 # home-assistant
        8384 # syncthing web GUI
        8443 # incus https
        22000 # syncthing sync
        9080 # falcon-cook web UI
      ];
      trustedInterfaces = [ "br0" "incusbr0" ];
    };
  };

#   systemd.network = {
#     enable = true;
#     networks."enp0s31f6" = {
#       matchConfig = {
#         PermanentMACAddress = "1c:1b:0d:1b:44:c4";
#         Name = "enp0s31f6";
#       };
#       networkConfig = {
#         DHCP = "ipv4";
#         LinkLocalAddressing = "ipv6";
#         Address = "192.168.1.43/24";
#         IPv6AcceptRA = true;
#       };
#       dns = [
#         "8.8.8.8"
#         "4.4.4.4"
#       ];
#       routes = [
#         {
#           Destination = "0.0.0.0/0";
#           Gateway = "192.168.1.1";
#         }
#       ];
#     };
#   };

  users.users = {
    james = {
      hashedPasswordFile = "/var/lib/private/james.pw";
      shell = pkgs.fish;
      isNormalUser = true;
      openssh.authorizedKeys.keys = [
        "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQDVFCuncf2UzPNMH2qAupg0/8L3pIH6Y86lyfWa6nke/haXITT9xKsjLrau2aAGoyPBpgFah6TIqPIEaHCm8OjYzcpHQLRXbu3mCAK70E23ud8zubBiEZ3GSdvhedrNvxgo9p84UaEIPhDik30HzSiiv2oYrUmnnPFdacMXG8Q99khvSKnC15jylINFDAdzETKidDMV/p0xn5zVydwCxNzChJOb5nXzdTwXZ1YiB1vgRuGeOjZ77SwoTWkqFfDaUT4B7U88pTwOnAvQOIVd9LCQzcMUucAL4QdHK6XXtAciJUrG8I+h4xDt/JmpsQ4WbeYFukQt6pf1cpxSLWPigMhmFAygZZEft+gXkszELpMA6DBqy+VLjJ0/sNZzZvR7UwhG1n9o2OLdwxyw0Shxm0ZeFeFYNeNp6AaficHPEH+wGQuvgHuN35ZEgAw8MGLSoDdDPOxn5Py7gtz5fK4gSN+QtkaNFRIUZULoyBRDxr6SFVqnVvw8CxuCvkKfoygMXQk= james@cow"
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIM7h+Nhdy92a1fd8yEaqZUBuF/HeHRJBlujusEwApCrn hatch"  # muse
      ];
      extraGroups = [ 
        "incus-admin"
        "wheel"
      ];
    };
  };

  programs.fish.enable = true;
  security.sudo.wheelNeedsPassword = false;

  systemd.tmpfiles.rules = [
    # Make sure all the private permissions are set correctly
    "z /var/lib/private 0555 root root"
    "z /var/lib/private/james.pw 0600 root root"
    "z /var/lib/private/syncthing-key.pem 0400 james users"
    "z /var/lib/private/syncthing-cert.pem 0440 james users"
    "z /var/lib/private/linkwarden.env 0400 linkwarden linkwarden"
    "z /var/lib/private/linkwarden_api_token 0400 root root"

    # SSH keys
    "f+ /home/james/.ssh/id_rsa.pub 0644 james users"
    "w /home/james/.ssh/id_rsa.pub - - - - ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQDVFCuncf2UzPNMH2qAupg0/8L3pIH6Y86lyfWa6nke/haXITT9xKsjLrau2aAGoyPBpgFah6TIqPIEaHCm8OjYzcpHQLRXbu3mCAK70E23ud8zubBiEZ3GSdvhedrNvxgo9p84UaEIPhDik30HzSiiv2oYrUmnnPFdacMXG8Q99khvSKnC15jylINFDAdzETKidDMV/p0xn5zVydwCxNzChJOb5nXzdTwXZ1YiB1vgRuGeOjZ77SwoTWkqFfDaUT4B7U88pTwOnAvQOIVd9LCQzcMUucAL4QdHK6XXtAciJUrG8I+h4xDt/JmpsQ4WbeYFukQt6pf1cpxSLWPigMhmFAygZZEft+gXkszELpMA6DBqy+VLjJ0/sNZzZvR7UwhG1n9o2OLdwxyw0Shxm0ZeFeFYNeNp6AaficHPEH+wGQuvgHuN35ZEgAw8MGLSoDdDPOxn5Py7gtz5fK4gSN+QtkaNFRIUZULoyBRDxr6SFVqnVvw8CxuCvkKfoygMXQk= james@cow\n"
    "z /var/lib/private/id_rsa 0600 james users"
    "L+ /home/james/.ssh/id_rsa - - - - /var/lib/private/id_rsa"

    # Tuckr symlink
    "L+ /home/james/.config/dotfiles - - - - /home/james/sync/configs/dotfiles"
  ];

  systemd.timers."linkwarden-backup" = {
    description = "Backup Linkwarden data";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "weekly";
      Persistent = true;
      Unit = "linkwarden-backup.service";
    };
  };

  systemd.services."linkwarden-backup" = {
    script = ''
      /run/current-system/sw/bin/curl  --request GET \
            --url http://192.168.1.43:3000/api/v1/migration \
            --header 'Accept: application/json' \
            --header "Authorization: Bearer $(cat /var/lib/private/linkwarden_api_token)" \
            --output /data/linkwarden-backup.json
    '';
    serviceConfig = {
      Type = "oneshot";
      User = "root";
    };
  };

  services.audiobookshelf = {
    enable = true;
    host = "0.0.0.0";
    port = 13378;
    openFirewall = true;
  };

  services.deluge = {
    enable = true;
    web.enable = true;
    web.openFirewall = true;
    web.port = 8112;
  };

  services.home-assistant = {
    enable = true;
    # openFirewall = true;  # Can only be used in declarative config

    # config = {
    # http.server_port = 8123;
    # http.server_host = "0.0.0.0";
    # };
    config = null;
    lovelaceConfig = null;
    configDir = "/etc/home-assistant";

    # package = pkgs.home-assistant.override {
    #   extraPackages = ps: [ ps.pynacl ];
    # };
    # package = (pkgs.callPackage pkgs.path {
    #   inherit (pkgs) home-assistant;
    # }).home-assistant.override {
    #   extraPackages = ps: [ ps.pynacl ];
    # };

    package = pkgs.home-assistant.override {
      extraPackages = ps: [
        ps.aiodhcpwatcher
        ps.aiodiscover
        ps.aiousbwatcher
        ps.async-upnp-client
        ps.getmac
        ps.go2rtc-client
        ps.hassil
        ps.home-assistant-intents
        ps.mutagen
        ps.pynacl
        ps.pyserial
        ps.pysilero-vad
        ps.pyspeex-noise
      ];
    };

    extraComponents = [
      # "analytics"
      "google"
      "google_assistant"
      "google_drive"
      "google_mail"
      "google_maps"
      "google_photos"
      "google_translate"
      "isal"
      "met"
      "nest"
      "radio_browser"
      "spotify"
      "tailscale"
      "tplink"
    ];
  };

  services.jellyfin = {
    enable = true;
    openFirewall = true;
  };

  services.linkwarden = {
    enable = true;
    enableRegistration = true;
    environmentFile = "/var/lib/private/linkwarden.env";
    host = "0.0.0.0";
    port = 3000;
    openFirewall = true;
  };

  services.mealie = {
    enable = true;
    listenAddress = "0.0.0.0";
    port = 9000;
    openFirewall = true;
    settings = {
      TZ = "America/Chicago";
    };
  };

  # The mealie module uses DynamicUser, whose state directory lives under
  # /var/lib/private -- but this config pins /var/lib/private to 0555
  # (syncthing, running as james, traverses it for its key file), and
  # systemd refuses to set up a DynamicUser state directory there
  # (status 238/STATE_DIRECTORY). Give mealie a static user instead,
  # the same pattern linkwarden uses.
  users.users.mealie = {
    isSystemUser = true;
    group = "mealie";
    home = "/var/lib/mealie";
  };
  users.groups.mealie = { };
  systemd.services.mealie.serviceConfig.DynamicUser = lib.mkForce false;

  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };

  services.samba = {
    enable = true;
    openFirewall = true;
    settings = {
      global = {
        "workgroup" = "WORKGROUP";
        "server string" = "NixOS Server";
        "map to guest" = "Bad User";
        "guest account" = "james";
        "security" = "user";
      };
      "public" = {
        path = "/home/james/share";
        "guest ok" = true;
        "valid users" = [ "james" ];
        "read only" = false;
        "browsable" = true;
        "create mask" = "0644";
        "directory mask" = "0755";
        "force user" = "james";
        "force group" = "users";
        "public" = true;
      };
    };
  };

  services.samba-wsdd = {
    enable = true;
    openFirewall = true;
  };

  services.syncthing = {
    enable = true;
    openDefaultPorts = true; # This does NOT open the web GUI port, 8384 opened in networking.firewall.allowedTCPPorts
    guiAddress = "0.0.0.0:8384";
    user = "james";
    group = "users";
    configDir = "/home/james/.syncthingconfig"; # if ~/.config/syncthing, nixos will create ~/.config owned by root
    # extraFlags = [ "--no-default-folder" ]; # Don't create default ~/Sync folder
    key = "/var/lib/private/syncthing-key.pem";
    cert = "/var/lib/private/syncthing-cert.pem";
    settings = {
      devices = {
        "pixel8" = {
          id = "KPVQJ5S-WJ4YTRN-5R5JSXU-ARIIPIN-3I7TC3R-M6Q26RG-2XAP3B6-RVXI5QE";
        };
        "cow" = {
          id = "7BSDDTD-QF5PTSR-L24GNLA-3KWU66Y-OAMPDBW-YGGPF2X-LR57MTA-UPMPKAQ";
        };
      };
      folders = {
        "pixel_8_jr4z-photos" = {
          label = "pixel 8 photos";
          path = "/home/james/sync/pixel8_photos";
          devices = [
            "pixel8"
            "cow"
          ];
        };
        "odl0c-z0c4d" = {
          label = "phone sync";
          path = "/home/james/sync/phone";
          devices = [
            "pixel8"
            "cow"
          ];
        };
        "jhuqq-vp3qp" = {
          label = "configs";
          path = "/home/james/sync/configs";
          devices = [ "cow" ];
        };
        "nwgye-qxqhz" = {
          label = "james crap";
          path = "/home/james/sync/james_crap";
          devices = [ "cow" ];
        };
        "jaurg-xzbvu" = {
          label = "pics";
          path = "/home/james/sync/pics";
          devices = [ "cow" ];
        };
      };
    };
  };

  services.tailscale = {
    enable = true;
    authKeyFile = "/var/lib/private/tailscale_auth_key";
  };
  
  virtualisation = {
    incus.enable = true;
    # incus.preseed = {};
    # config:
    #   core.https_address: '[::]:8443'
    #   images.auto_update_interval: "0"
    # networks:
    # - config:
    #     ipv4.address: auto
    #     ipv6.address: auto
    #   description: ""
    #   name: incusbr0
    #   type: ""
    #   project: default
    # storage_pools: []
    # storage_volumes: []
    # profiles:
    # - config: {}
    #   description: ""
    #   devices:
    #     eth0:
    #       name: eth0
    #       network: incusbr0
    #       type: nic
    #   name: default
    #   project: default
    # projects: []
    # certificates: []
    # cluster: null
    
    # systemctl list-units 'podman-*'
    oci-containers.containers = {
      falcon-cook = {
        image = "falcon-cook:latest";
        # Built on cow and piped in:
        #   docker build -t falcon-cook:latest ~/c/falcon-cook
        #   docker save falcon-cook:latest | ssh james@192.168.1.43 docker load
        #   ssh james@192.168.1.43 'sudo systemctl restart docker-falcon-cook'
        # RW mount: falcon-cook writes recipe edits back to /recipes.
        ports = [ "9080:9080" ];
        volumes = [
          "/home/james/cooklang:/recipes"
        ];
      };
      dispatcharr = {
        image = "ghcr.io/dispatcharr/dispatcharr:latest";
        ports = [ "9191:9191" ];
        volumes = [
          "dispatcharr_data:/data"
        ];
      };
      # remux = {
      #   image = "ghcr.io/lostb1t/remux:latest";
      #   ports = [ "3080:3000" ];
      #   volumes = [
      #     "/data:/data"
      #   ];
      # };
    };
  };
}
