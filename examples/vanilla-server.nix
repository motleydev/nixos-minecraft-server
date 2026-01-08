# Example: Vanilla Minecraft Server Configuration
# This shows how to define a new Minecraft server instance

{ config, lib, pkgs, ... }:

{
  # Import the minecraft server module
  imports = [ ../modules/minecraft-server.nix ];

  # Enable and configure the server
  services.minecraft-server-custom = {
    enable = true;
    eula = true;  # Required: Accept Minecraft EULA
    
    serverType = "vanilla";  # Options: vanilla, paper, fabric
    memory = "2G";
    
    serverProperties = {
      # Server basics
      server-port = 25565;
      motd = "Welcome to our Vanilla Server!";
      max-players = 20;
      
      # Gameplay settings
      difficulty = "normal";
      gamemode = "survival";
      pvp = true;
      
      # World settings
      level-name = "world";
      level-seed = "";  # Leave empty for random seed
      level-type = "minecraft:normal";
      spawn-protection = 16;
      
      # Performance
      view-distance = 10;
      simulation-distance = 10;
      
      # Security
      online-mode = true;  # Verify players with Mojang
      enable-command-block = false;
      white-list = false;
    };
    
    openFirewall = true;
  };
}
