{
      description = "Reproducible NixOS Minecraft server setup with MicroVM support";

        inputs = {
                nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.05";
                    
                        microvm = {
                                  url = "github:astro/microvm.nix";
                                        inputs.nixpkgs.follows = "nixpkgs";
                        };
                            
                                nix-minecraft = {
                                          url = "github:Infinidoge/nix-minecraft";
                                                inputs.nixpkgs.follows = "nixpkgs";
                                };
        };

          outputs = { self, nixpkgs, microvm, nix-minecraft, ... }@inputs: 
            let
                system = "x86_64-linux";
                    pkgs = nixpkgs.legacyPackages.${system};
                        
                            # Helper function to create a Minecraft server MicroVM
                                mkMinecraftMicroVM = { name, serverConfig, resources ? {} }:
                                      let
                                              defaultResources = {
                                                          vcpu = 2;
                                                                    memMiB = 2048;
                                                                              diskSizeMiB = 10240;
                                              };
                                                      finalResources = defaultResources // resources;
                                                            in {
                                                                        inherit pkgs;
                                                                                config = {
                                                                                              imports = [ 
                                                                                                            self.nixosModules.minecraft-server
                                                                                              ];
                                                                                                        
                                                                                                                  microvm = {
                                                                                                                                vcpu = finalResources.vcpu;
                                                                                                                                            mem = finalResources.memMiB;
                                                                                                                                                        
                                                                                                                                                                    volumes = [{
                                                                                                                                                                                      mountPoint = "/var/lib/minecraft";
                                                                                                                                                                                                    image = "minecraft-${name}.img";
                                                                                                                                                                                                                  size = finalResources.diskSizeMiB;
                                                                                                                                                                    }];
                                                                                                                                                                                
                                                                                                                                                                                            interfaces = [{
                                                                                                                                                                                                              type = "tap";
                                                                                                                                                                                                                            id = "vm-${name}";
                                                                                                                                                                                                                                          mac = "02:00:00:00:00:01";
                                                                                                                                                                                            }];
                                                                                                                                                                                                        
                                                                                                                                                                                                                    shares = [{
                                                                                                                                                                                                                                      source = "/nix/store";
                                                                                                                                                                                                                                                    mountPoint = "/nix/.ro-store";
                                                                                                                                                                                                                                                                  tag = "ro-store";
                                                                                                                                                                                                                                                                                proto = "virtiofs";
                                                                                                                                                                                                                    }];
                                                                                                                  };
                                                                                                                            
                                                                                                                                      networking.hostName = name;
                                                                                                                                                
                                                                                                                                                          services.minecraft-server-custom = serverConfig // {
                                                                                                                                                                        enable = true;
                                                                                                                                                          };
                                                                                };
                                                            };
                                                              in {
                                                                    # NixOS modules for reuse
                                                                        nixosModules = {
                                                                                  microvm-host = import ./modules/microvm-host.nix;
                                                                                        minecraft-server = import ./modules/minecraft-server.nix;
                                                                        };

                                                                            # Host system configuration (runs on Proxmox VM)
                                                                                nixosConfigurations.microvm-host = nixpkgs.lib.nixosSystem {
                                                                                          inherit system;
                                                                                                specialArgs = { inherit inputs self; };
                                                                                                      modules = [
                                                                                                                microvm.nixosModules.host
                                                                                                                        self.nixosModules.microvm-host
                                                                                                                                ./hosts/microvm-host.nix
                                                                                                      ];
                                                                                };

                                                                                    # Example MicroVM configurations
                                                                                        microvm = {
                                                                                                  vanilla = mkMinecraftMicroVM {
                                                                                                            name = "mc-vanilla";
                                                                                                                    serverConfig = {
                                                                                                                                  serverType = "vanilla";
                                                                                                                                            memory = "2G";
                                                                                                                                                      serverProperties = {
                                                                                                                                                                    server-port = 25565;
                                                                                                                                                                                motd = "Vanilla Minecraft Server";
                                                                                                                                                                                            max-players = 20;
                                                                                                                                                                                                        difficulty = "normal";
                                                                                                                                                      };
                                                                                                                    };
                                                                                                                            resources = {
                                                                                                                                          vcpu = 2;
                                                                                                                                                    memMiB = 3072;
                                                                                                                            };
                                                                                                  };

                                                                                                        paper = mkMinecraftMicroVM {
                                                                                                                    name = "mc-paper";
                                                                                                                            serverConfig = {
                                                                                                                                          serverType = "paper";
                                                                                                                                                    memory = "4G";
                                                                                                                                                              serverProperties = {
                                                                                                                                                                            server-port = 25566;
                                                                                                                                                                                        motd = "Paper Minecraft Server";
                                                                                                                                                                                                    max-players = 50;
                                                                                                                                                              };
                                                                                                                            };
                                                                                                                                    resources = {
                                                                                                                                                  vcpu = 4;
                                                                                                                                                            memMiB = 6144;
                                                                                                                                    };
                                                                                                        };
                                                                                        };

                                                                                            # Development shell for working with this repo
                                                                                                devShells.${system}.default = pkgs.mkShell {
                                                                                                          packages = with pkgs; [
                                                                                                                    nixos-rebuild
                                                                                                                            nil
                                                                                                          ];
                                                                                                };
                                                              };
}# Minecraft Server NixOS Module
# Provides a composable configuration for running Minecraft servers

{ config, lib, pkgs, ... }:

with lib;

let
  cfg = config.services.minecraft-server-custom;
    
      # Convert server properties to the format Minecraft expects
        serverPropertiesFile = pkgs.writeText "server.properties" (
                concatStringsSep "\n" (
                          mapAttrsToList (name: value: "${name}=${toString value}") cfg.serverProperties
                )
        );

          # Server type to package mapping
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
                                                  description = "Type of Minecraft server to run";
                            };

                                memory = mkOption {
                                          type = types.str;
                                                default = "2G";
                                                      description = "Maximum memory allocation for the server (e.g., '2G', '4G')";
                                };

                                    minMemory = mkOption {
                                              type = types.str;
                                                    default = cfg.memory;
                                                          description = "Minimum memory allocation for the server";
                                    };

                                        dataDir = mkOption {
                                                  type = types.path;
                                                        default = "/var/lib/minecraft";
                                                              description = "Directory to store server data";
                                        };

                                            user = mkOption {
                                                      type = types.str;
                                                            default = "minecraft";
                                                                  description = "User account under which the server runs";
                                            };

                                                group = mkOption {
                                                          type = types.str;
                                                                default = "minecraft";
                                                                      description = "Group under which the server runs";
                                                };

                                                    serverProperties = mkOption {
                                                              type = types.attrsOf types.anything;
                                                                    default = {};
                                                                          description = "Minecraft server.properties settings";
                                                                                example = literalExpression ''
                                                                                        {
                                                                                                      server-port = 25565;
                                                                                                                motd = "Welcome to our server!";
                                                                                                                          max-players = 20;
                                                                                                                                    difficulty = "normal";
                                                                                                                                              gamemode = "survival";
                                                                                                                                                        enable-command-block = false;
                                                                                                                                                                  spawn-protection = 16;
                                                                                        }
                                                                                              '';
                                                    };

                                                        jvmOpts = mkOption {
                                                                  type = types.listOf types.str;
                                                                        default = [];
                                                                              description = "Additional JVM options";
                                                                                    example = [ "-XX:+UseG1GC" "-XX:+ParallelRefProcEnabled" ];
                                                        };

                                                            autoStart = mkOption {
                                                                      type = types.bool;
                                                                            default = true;
                                                                                  description = "Whether to start the server automatically on boot";
                                                            };

                                                                openFirewall = mkOption {
                                                                          type = types.bool;
                                                                                default = true;
                                                                                      description = "Whether to open the firewall for the Minecraft port";
                                                                };

                                                                    eula = mkOption {
                                                                              type = types.bool;
                                                                                    default = false;
                                                                                          description = "Accept Minecraft EULA (required to run server)";
                                                                    };

                                                                        ops = mkOption {
                                                                                  type = types.listOf types.str;
                                                                                        default = [];
                                                                                              description = "List of player usernames to grant operator status";
                                                                        };

                                                                            whitelist = mkOption {
                                                                                      type = types.listOf types.str;
                                                                                            default = [];
                                                                                                  description = "List of whitelisted player usernames";
                                                                            };

                                                                                enableWhitelist = mkOption {
                                                                                          type = types.bool;
                                                                                                default = false;
                                                                                                      description = "Enable whitelist enforcement";
                                                                                };
                  };

                    config = mkIf cfg.enable {
                            assertions = [
                                      {
                                                assertion = cfg.eula;
                                                        message = "You must accept the Minecraft EULA by setting services.minecraft-server-custom.eula = true";
                                      }
                            ];

                                users.users.${cfg.user} = {
                                          isSystemUser = true;
                                                group = cfg.group;
                                                      home = cfg.dataDir;
                                                            createHome = true;
                                };

                                    users.groups.${cfg.group} = {};

                                        networking.firewall.allowedTCPPorts = mkIf cfg.openFirewall [
                                                  (cfg.serverProperties.server-port or 25565)
                                        ];

                                            networking.firewall.allowedUDPPorts = mkIf cfg.openFirewall [
                                                      (cfg.serverProperties.server-port or 25565)
                                            ];

                                                systemd.services.minecraft-server = {
                                                          description = "Minecraft Server (${cfg.serverType})";
                                                                wantedBy = mkIf cfg.autoStart [ "multi-user.target" ];
                                                                      after = [ "network.target" ];

                                                                            preStart = ''
                                                                                    # Ensure data directory exists
                                                                                            mkdir -p ${cfg.dataDir}
                                                                                                    
                                                                                                            # Copy server properties
                                                                                                                    cp ${serverPropertiesFile} ${cfg.dataDir}/server.properties
                                                                                                                            
                                                                                                                                    # Accept EULA
                                                                                                                                            echo "eula=true" > ${cfg.dataDir}/eula.txt
                                                                                                                                                    
                                                                                                                                                            # Set up ops file if ops are defined
                                                                                                                                                                    ${optionalString (cfg.ops != []) ''
                                                                                                                                                                              echo '${builtins.toJSON (map (op: { name = op; level = 4; bypassesPlayerLimit = true; }) cfg.ops)}' > ${cfg.dataDir}/ops.json
                                                                                                                                                                                      ''}
                                                                                                                                                                                              
                                                                                                                                                                                                      # Set up whitelist if enabled
                                                                                                                                                                                                              ${optionalString cfg.enableWhitelist ''
                                                                                                                                                                                                                        echo '${builtins.toJSON (map (p: { name = p; }) cfg.whitelist)}' > ${cfg.dataDir}/whitelist.json
                                                                                                                                                                                                                                ''}
                                                                                                                                                                                                                                        
                                                                                                                                                                                                                                                # Set ownership
                                                                                                                                                                                                                                                        chown -R ${cfg.user}:${cfg.group} ${cfg.dataDir}
                                                                                                                                                                                                                                                              '';
                                                                                                                                                                                                                                                              
                                                                                                                                                                                                                                                                    serviceConfig = {
                                                                                                                                                                                                                                                                                Type = "simple";
                                                                                                                                                                                                                                                                                        User = cfg.user;
                                                                                                                                                                                                                                                                                                Group = cfg.group;
                                                                                                                                                                                                                                                                                                        WorkingDirectory = cfg.dataDir;
                                                                                                                                                                                                                                                                                                                
                                                                                                                                                                                                                                                                                                                        ExecStart = concatStringsSep " " ([
                                                                                                                                                                                                                                                                                                                                      "${pkgs.jdk17}/bin/java"
                                                                                                                                                                                                                                                                                                                                                "-Xms${cfg.minMemory}"
                                                                                                                                                                                                                                                                                                                                                          "-Xmx${cfg.memory}"
                                                                                                                                                                                                                                                                                                                        ] ++ cfg.jvmOpts ++ [
                                                                                                                                                                                                                                                                                                                                      "-jar"
                                                                                                                                                                                                                                                                                                                                                "${serverPackage}/lib/minecraft/server.jar"
                                                                                                                                                                                                                                                                                                                                                          "nogui"
                                                                                                                                                                                                                                                                                                                        ]);

                                                                                                                                                                                                                                                                                                                                Restart = "on-failure";
                                                                                                                                                                                                                                                                                                                                        RestartSec = "10s";

                                                                                                                                                                                                                                                                                                                                                # Security hardening
                                                                                                                                                                                                                                                                                                                                                        NoNewPrivileges = true;
                                                                                                                                                                                                                                                                                                                                                                PrivateTmp = true;
                                                                                                                                                                                                                                                                                                                                                                        ProtectSystem = "strict";
                                                                                                                                                                                                                                                                                                                                                                                ProtectHome = true;
                                                                                                                                                                                                                                                                                                                                                                                        ReadWritePaths = [ cfg.dataDir ];
                                                                                                                                                                                                                                                                    };
                                                };

                                                    # Backup service (optional, runs daily)
                                                        systemd.services.minecraft-backup = {
                                                                  description = "Backup Minecraft server data";
                                                                        startAt = "daily";
                                                                              
                                                                                    serviceConfig = {
                                                                                                Type = "oneshot";
                                                                                                        User = cfg.user;
                                                                                                                Group = cfg.group;
                                                                                    };

                                                                                          script = ''
                                                                                                  BACKUP_DIR="${cfg.dataDir}/backups"
                                                                                                          mkdir -p "$BACKUP_DIR"
                                                                                                                  TIMESTAMP=$(date +%Y%m%d_%H%M%S)
                                                                                                                          tar -czf "$BACKUP_DIR/world_$TIMESTAMP.tar.gz" -C ${cfg.dataDir} world
                                                                                                                                  
                                                                                                                                          # Keep only last 7 backups
                                                                                                                                                  ls -t "$BACKUP_DIR"/world_*.tar.gz | tail -n +8 | xargs -r rm
                                                                                                                                                        '';
                                                        };
                    };
              }
                                                                                    }
                                                        }
                                                                                                                                                                                                                                                                                                                        ]
                                                                                                                                                                                                                                                                                                                        ])
                                                                                                                                                                                                                                                                    }}}
                                                }
                                            ]
                                        ]
                                }
                                      }
                            ]
                    }
                                                                                }
                                                                            }
                                                                        }
                                                                    }
                                                                }
                                                            }
                                                        }
                                                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                  }
              }
            }
                )
        )
                                                                                                          ]
                                                                                                }
                                                                                                                                    }
                                                                                                                                                              }
                                                                                                                            }
                                                                                                        }
                                                                                                                            }
                                                                                                                                                      }
                                                                                                                    }
                                                                                                  }
                                                                                        }
                                                                                                      ]
                                                                                }
                                                                        }
                                                              }
                                                                                                                                                          }
                                                                                                                                                                                                                    }]
                                                                                                                                                                                            }]
                                                                                                                                                                    }]
                                                                                                                  }
                                                                                              ]
                                                                                }
                                                            }
                                              }
                                }
                        }
        }
}