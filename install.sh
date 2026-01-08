#!/usr/bin/env bash
# NixOS Installation Script for Proxmox VM
# Run this from the NixOS live environment

set -euo pipefail

DISK="${DISK:-/dev/sda}"
HOSTNAME="${HOSTNAME:-microvm-host}"
REPO_URL="https://github.com/motleydev/nixos-minecraft-server"

echo "=== NixOS Minecraft Server Installation ==="
echo "Target disk: $DISK"
echo "Hostname: $HOSTNAME"
echo ""

# Confirm before proceeding
read -p "This will ERASE $DISK. Continue? [y/N] " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Aborted."
    exit 1
fi

echo "=== Partitioning disk ==="
parted -s "$DISK" -- mklabel gpt
parted -s "$DISK" -- mkpart primary 512MB -8GB
parted -s "$DISK" -- mkpart primary linux-swap -8GB 100%
parted -s "$DISK" -- mkpart ESP fat32 1MB 512MB
parted -s "$DISK" -- set 3 esp on

echo "=== Formatting partitions ==="
mkfs.ext4 -L nixos "${DISK}1"
mkswap -L swap "${DISK}2"
mkfs.fat -F 32 -n boot "${DISK}3"

echo "=== Mounting filesystems ==="
mount /dev/disk/by-label/nixos /mnt
mkdir -p /mnt/boot
mount /dev/disk/by-label/boot /mnt/boot
swapon /dev/disk/by-label/swap

echo "=== Generating initial config ==="
nixos-generate-config --root /mnt

echo "=== Cloning configuration repository ==="
nix-shell -p git --run "git clone $REPO_URL /mnt/etc/nixos/minecraft-server"

echo "=== Creating configuration.nix ==="
cat > /mnt/etc/nixos/configuration.nix << 'CONFEOF'
{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./minecraft-server/hosts/microvm-host.nix
  ];

  # Bootloader
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "microvm-host";

  # Enable flakes
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  system.stateVersion = "24.05";
}
CONFEOF

echo "=== Installing NixOS ==="
nixos-install --no-root-passwd

echo ""
echo "=== Installation complete! ==="
echo "You can now reboot into your new system."
echo ""
echo "After rebooting, run:"
echo "  cd /etc/nixos/minecraft-server"
echo "  sudo nixos-rebuild switch --flake .#microvm-host"
