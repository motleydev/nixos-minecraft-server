# MicroVM Host Module
# Provides configuration for the NixOS host that runs MicroVMs
{ config, lib, pkgs, ... }:

{
  options.services.microvm-host = {
    enable = lib.mkEnableOption "MicroVM host configuration";
    
    bridgeName = lib.mkOption {
      type = lib.types.str;
      default = "br0";
      description = "Name of the network bridge for MicroVMs";
    };
  };

  config = lib.mkIf config.services.microvm-host.enable {
    # Enable microvm host features
    microvm.host.enable = true;

    # Network bridge for MicroVMs
    networking.bridges.${config.services.microvm-host.bridgeName} = {
      interfaces = [];
    };

    networking.interfaces.${config.services.microvm-host.bridgeName} = {
      useDHCP = true;
    };

    # NAT for MicroVMs
    networking.nat = {
      enable = true;
      internalInterfaces = [ config.services.microvm-host.bridgeName ];
      externalInterface = "eth0";
    };

    # Firewall rules for Minecraft ports
    networking.firewall = {
      enable = true;
      allowedTCPPorts = [ 22 25565 25566 25567 25568 25569 ];
      allowedUDPPorts = [ 25565 25566 25567 25568 25569 ];
    };

    # Useful packages for managing MicroVMs
    environment.systemPackages = with pkgs; [
      vim
      htop
      tmux
      git
    ];

    # Enable SSH
    services.openssh = {
      enable = true;
      settings.PasswordAuthentication = false;
    };
  };
}
