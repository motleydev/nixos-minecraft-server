# Host Configuration for Proxmox VM running MicroVMs
{ config, lib, pkgs, inputs, self, ... }:

{
  imports = [
    self.nixosModules.microvm-host
  ];

  # Enable MicroVM host
  services.microvm-host.enable = true;

  # Boot configuration for Proxmox VM
  boot.loader.grub = {
    enable = true;
    device = "/dev/sda";
  };

  boot.initrd.availableKernelModules = [
    "ata_piix" "uhci_hcd" "virtio_pci" "virtio_scsi" "sd_mod" "sr_mod"
  ];
  boot.kernelModules = [ "kvm-intel" "kvm-amd" ];

  # Filesystem configuration
  fileSystems."/" = {
    device = "/dev/sda1";
    fsType = "ext4";
  };

  # Network configuration
  networking = {
    hostName = "microvm-host";
    useDHCP = lib.mkDefault true;
  };

  # Time zone
  time.timeZone = "UTC";

  # Users
  users.users.admin = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    openssh.authorizedKeys.keys = [
      # Add your SSH public key here
      # "ssh-rsa AAAA..."
    ];
  };

  # Allow passwordless sudo for wheel group
  security.sudo.wheelNeedsPassword = false;

  # Enable QEMU guest agent for Proxmox integration
  services.qemuGuest.enable = true;

  # System packages
  environment.systemPackages = with pkgs; [
    vim
    git
    htop
    tmux
  ];

  # NixOS version
  system.stateVersion = "24.05";
}
