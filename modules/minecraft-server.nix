# Minecraft Server NixOS Module
{ config, lib, pkgs, ... }:

with lib;

let
  cfg = config.services.minecraft-server-custom;
  
  serverPropertiesFile = pkgs.writeText "server.properties" (
    concatStringsSep "\n" (
      mapAttrsToList (name: value: "${name}=${toString value}") cfg.serverProperties
    )
  );

  serverPackages = {
    vanilla = pkgs.minecraft-server;
    paper = pkgs.papermc;
    fabric = pkgs.fabricServers.fabric;
  };

  serverPackage = serverPackages.${cfg.serverType} or pkgs.minecraft-server;

in {
  options.services.minecraft-server-custom = {
    enable = mkEnableOption "Custom Minecraft server";

    serverType = mkOption {
      type = types.enum [ "vanilla" "paper" "fabric" ];
      default = "vanilla";
      description = "Type of Minecraft server";
    };

    memory = mkOption {
      type = types.str;
      default = "2G";
      description = "Max memory allocation";
    };

    dataDir = mkOption {
      type = types.path;
      default = "/var/lib/minecraft";
    };

    serverProperties = mkOption {
      type = types.attrsOf types.anything;
      default = {};
    };

    eula = mkOption {
      type = types.bool;
      default = false;
    };

    openFirewall = mkOption {
      type = types.bool;
      default = true;
    };
  };

  config = mkIf cfg.enable {
    assertions = [{
      assertion = cfg.eula;
      message = "You must accept the Minecraft EULA";
    }];

    users.users.minecraft = {
      isSystemUser = true;
      group = "minecraft";
      home = cfg.dataDir;
    };
    users.groups.minecraft = {};

    networking.firewall.allowedTCPPorts = mkIf cfg.openFirewall [
      (cfg.serverProperties.server-port or 25565)
    ];

    systemd.services.minecraft-server = {
      description = "Minecraft Server";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];

      preStart = ''
        mkdir -p ${cfg.dataDir}
        cp ${serverPropertiesFile} ${cfg.dataDir}/server.properties
        echo "eula=true" > ${cfg.dataDir}/eula.txt
        chown -R minecraft:minecraft ${cfg.dataDir}
      '';

      serviceConfig = {
        Type = "simple";
        User = "minecraft";
        WorkingDirectory = cfg.dataDir;
        ExecStart = "${pkgs.jdk17}/bin/java -Xmx${cfg.memory} -jar ${serverPackage}/lib/minecraft/server.jar nogui";
        Restart = "on-failure";
      };
    };
  };
}
