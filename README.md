# NixOS Minecraft Server with MicroVM Support

Reproducible NixOS Minecraft server setup with MicroVM support for Proxmox VMs. Easily spin up and tear down multiple Minecraft server instances with different configurations.

## Features

- **Declarative Configuration**: Define your Minecraft servers in Nix
- **MicroVM Support**: Run multiple isolated servers on a single host
- **Composable**: Mix and match server types (Vanilla, Paper, Fabric)
- **Reproducible**: Same configuration = same server, every time
- **Easy Management**: Start/stop servers with systemd commands

## Quick Start

### 1. Install on Proxmox VM

Boot a NixOS ISO in a Proxmox VM, then run:

```bash
# Download and run the install script
curl -sL https://raw.githubusercontent.com/motleydev/nixos-minecraft-server/main/install.sh | bash
```

Or manually:

```bash
# Clone this repo
git clone https://github.com/motleydev/nixos-minecraft-server.git
cd nixos-minecraft-server

# Run installation
sudo ./install.sh
```

### 2. After Installation

```bash
cd /etc/nixos/minecraft-server
sudo nixos-rebuild switch --flake .#microvm-host
```

## Configuration

### Defining a New Server

Create a new file in your configuration:

```nix
# my-server.nix
{ config, lib, pkgs, ... }:

{
  imports = [ ./modules/minecraft-server.nix ];

  services.minecraft-server-custom = {
    enable = true;
    eula = true;
    
    serverType = "paper";  # vanilla, paper, or fabric
    memory = "4G";
    
    serverProperties = {
      server-port = 25565;
      motd = "My Awesome Server";
      max-players = 50;
      difficulty = "hard";
      gamemode = "survival";
    };
  };
}
```

### Server Types

| Type | Description | Best For |
|------|-------------|----------|
| `vanilla` | Official Minecraft server | Purists, simple setups |
| `paper` | High-performance fork | Large servers, plugins |
| `fabric` | Lightweight mod loader | Modded servers |

### Server Properties

Common `serverProperties` options:

```nix
serverProperties = {
  # Network
  server-port = 25565;
  
  # Players
  max-players = 20;
  white-list = false;
  online-mode = true;
  
  # Gameplay
  difficulty = "normal";  # peaceful, easy, normal, hard
  gamemode = "survival";  # survival, creative, adventure, spectator
  pvp = true;
  
  # World
  level-name = "world";
  level-seed = "your-seed-here";
  level-type = "minecraft:normal";
  spawn-protection = 16;
  
  # Performance
  view-distance = 10;
  simulation-distance = 10;
  
  # Server info
  motd = "A Minecraft Server";
};
```

## Managing Servers

### Start/Stop Server

```bash
# Start server
sudo systemctl start minecraft-server

# Stop server
sudo systemctl stop minecraft-server

# View logs
sudo journalctl -u minecraft-server -f
```

### Running Multiple Servers

Each MicroVM runs as an independent server. Define multiple in your flake:

```nix
microvm = {
  survival = mkMinecraftMicroVM {
    name = "mc-survival";
    serverConfig = {
      serverType = "paper";
      memory = "4G";
      serverProperties.server-port = 25565;
    };
  };

  creative = mkMinecraftMicroVM {
    name = "mc-creative";
    serverConfig = {
      serverType = "vanilla";
      memory = "2G";
      serverProperties = {
        server-port = 25566;
        gamemode = "creative";
      };
    };
  };
};
```

## Directory Structure

```
nixos-minecraft-server/
├── flake.nix              # Main flake with inputs and outputs
├── install.sh             # Automated installation script
├── modules/
│   ├── minecraft-server.nix   # Minecraft server module
│   └── microvm-host.nix       # MicroVM host configuration
├── hosts/
│   └── microvm-host.nix       # Proxmox VM configuration
└── examples/
    └── vanilla-server.nix     # Example server config
```

## Requirements

- Proxmox VE (or any virtualization platform)
- NixOS 24.05 or later
- Minimum 4GB RAM for host + 2GB per Minecraft server
- 100GB disk space recommended

## Troubleshooting

### Server won't start

1. Check EULA acceptance: `services.minecraft-server-custom.eula = true;`
2. Check logs: `sudo journalctl -u minecraft-server -e`
3. Verify firewall: `sudo iptables -L -n`

### Can't connect to server

1. Check port is correct in server.properties
2. Verify firewall allows the port
3. Check server is running: `systemctl status minecraft-server`

### Performance issues

- Increase memory allocation
- Use Paper instead of Vanilla
- Reduce view-distance and simulation-distance
- Enable JVM optimizations in `jvmOpts`

## License

MIT License - see [LICENSE](LICENSE) file.
