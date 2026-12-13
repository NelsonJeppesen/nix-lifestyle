# LG Gram 17 2022 (17Z90Q, Intel 12th Gen Alder Lake), always-on and headless.
# A remote node for Herdr + Claude Code, reached over SSH on Tailscale or the
# LAN. Never sleeps; the lid can stay closed.
{ lib, ... }:
{
  # Compatibility defaults for stateful services; do not bump during upgrades.
  system.stateVersion = "26.05";

  # Installation target. Verify the physical disk and replace this with its
  # /dev/disk/by-id identity on this host before any destructive install.
  disko.devices.disk.vdb.device = "/dev/nvme0n1";

  imports = [
    ../profiles/bootvine.nix
    ../profiles/headless-server.nix
    ../profiles/intel.nix
    ../profiles/lg_gram_common.nix
    ../profiles/networking.nix
    ../profiles/nix-ld.nix
    ../profiles/tailscale.nix
    ../profiles/x86_64.nix
  ];

  # GPU: i915 binds the Alder Lake iGPU natively. Loading it in initrd puts
  # bootvine (and a LUKS passphrase prompt) on the real KMS driver.
  boot.initrd.kernelModules = [ "i915" ];

  # No desktop profile enables NetworkManager here; Wi-Fi joins via nmcli.
  networking.networkmanager.enable = true;

  # SSH is open on every interface, and all traffic from private IPv4 ranges
  # (the LAN) is accepted. Tailnet traffic is allowed separately by the trusted
  # tailscale0 interface. The shared networking profile's KDE/Spotify Connect
  # ranges are cleared.
  networking.firewall = {
    allowedTCPPorts = [ 22 ];
    allowedTCPPortRanges = lib.mkForce [ ];
    allowedUDPPortRanges = lib.mkForce [ ];
    extraInputRules = ''
      ip saddr { 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 } accept
    '';
  };
  networking.nftables.enable = true;

  # The host sits in the overlap of two APs on the same SSID. NetworkManager's
  # default wpa_supplicant backend ping-pongs between the BSSIDs every few
  # minutes; iwd roams more conservatively by default.
  #
  # Periodic scanning stays on: `Scan.DisablePeriodicScan = true` also stops
  # iwd from discovering any SSID while disconnected. Radio power-save is
  # handled by the iwlwifi modprobe options below, not by iwd.
  networking.networkmanager.wifi.backend = "iwd";
  networking.wireless.iwd.settings = {
    General.EnableNetworkConfiguration = false;
  };

  # Keep the iwlwifi radio (AX211) out of power-save regardless of userspace.
  #
  # `cfg80211 ieee80211_regdom=US` pins the regulatory domain at module load.
  # Workaround: without it the kernel relies on beacon country IEs, and the
  # local APs broadcast a `US 4` triplet (6 GHz UNII-5 LPI, operating class
  # 137) that cfg80211 fails to parse:
  #
  #   cfg80211: failed to find band with country string 'us 4' and oper class 137
  #
  # cfg80211 then drops those BSS entries, so iwd's scan results come back
  # empty (2.4/5 GHz included). Remove the pin once that log line no longer
  # appears with it unset.
  hardware.wirelessRegulatoryDatabase = true;
  boot.extraModprobeConfig = ''
    options cfg80211 ieee80211_regdom=US
    options iwlwifi power_save=0 uapsd_disable=1
    options iwlmvm power_scheme=1
  '';
}
