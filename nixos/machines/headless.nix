# One-Netbook OneMix 4 (10.1" 2-in-1, i5-1130G7 Tiger Lake UP4, 2560x1600,
# 38.5 Wh), always-on and headless. A remote node for Herdr + Claude Code,
# reached over SSH on Tailscale or the LAN (headless.local). Never sleeps; the
# lid can stay closed.
#
# Identified from /proc and /sys: the firmware is a white-label Intel reference
# board (every DMI field is a placeholder, PCI subsystem 8086:7270), so the
# model is inferred from CPU, panel, Goodix pen digitizer and battery.
#
# Battery: neither the EC nor the firmware exposes a charge threshold
# (no charge_control_end_threshold), so TLP is not used and the pack sits at
# 100 % on AC. Check it for swelling from time to time.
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
    ../profiles/networking.nix
    ../profiles/nix-ld.nix
    ../profiles/tailscale.nix
    ../profiles/x86_64.nix
  ];

  # GPU: i915 binds the Tiger Lake Xe iGPU (8086:9a40) natively. Loading it in
  # initrd puts bootvine (and a LUKS passphrase prompt) on the real KMS driver.
  boot.initrd.kernelModules = [ "i915" ];

  # No desktop profile enables NetworkManager here; Wi-Fi joins via nmcli.
  networking.networkmanager.enable = true;

  # Only SSH (22/tcp) and mDNS (5353/udp) are open on the LAN, so the host is
  # safe on any Wi-Fi it joins. Everything else is reachable over the trusted
  # tailscale0 interface. The shared networking profile's KDE/Spotify Connect
  # ranges are cleared.
  networking.firewall = {
    allowedTCPPorts = [ 22 ];
    allowedUDPPorts = [ 5353 ];
    allowedTCPPortRanges = lib.mkForce [ ];
    allowedUDPPortRanges = lib.mkForce [ ];
  };
  networking.nftables.enable = true;

  # LAN name: systemd-resolved answers mDNS for `<hostName>.local` (here
  # headless.local), which macOS, iOS, Windows, Android and Linux resolve
  # without router config. Over the tailnet use MagicDNS (`headless`).
  # NetworkManager's per-connection default defers to resolved; pin it on so a
  # new Wi-Fi profile cannot turn it off. LLMNR (5355) is the Windows-only
  # legacy equivalent and stays off.
  services.resolved.settings.Resolve = {
    MulticastDNS = "yes";
    LLMNR = "no";
  };
  networking.networkmanager.connectionConfig."connection.mdns" = 2;

  # The host sits in the overlap of two APs on the same SSID. NetworkManager's
  # default wpa_supplicant backend ping-pongs between the BSSIDs every few
  # minutes; iwd roams more conservatively by default.
  #
  # Periodic scanning stays on: `Scan.DisablePeriodicScan = true` also stops
  # iwd from discovering any SSID while disconnected. Radio power-save is
  # handled by the iwlwifi modprobe options below, not by iwd.
  #
  # Band: the 2.4 GHz BSS (ch 6) measured 8.6 ms avg / 38 ms max to the
  # gateway; the 5 GHz BSS (ch 100, 160 MHz) 6 ms / 11 ms. iwd ranks by
  # estimated rate, but a quick autoconnect can miss the passive-scan DFS
  # channel and then never leaves a strong 2.4 GHz link (RoamThreshold -70).
  # Halving the 2.4 GHz rank makes 5 GHz win whenever both are seen, while
  # 2.4 GHz stays usable as a fallback.
  networking.networkmanager.wifi.backend = "iwd";
  networking.wireless.iwd.settings = {
    General.EnableNetworkConfiguration = false;
    Rank.BandModifier2_4GHz = 0.5;
  };

  # Bluetooth is unused on a headless host. Keeping the radio off removes
  # 2.4 GHz airtime sharing (iwlwifi BT coexistence) and an attack surface.
  boot.blacklistedKernelModules = [
    "btusb"
    "bluetooth"
  ];

  # CPU: intel_pstate (HWP) with the powersave governor already idles at
  # 400 MHz and turbos to 4.0 GHz on demand. EPP `balance_power` (the kernel
  # default on AC is `balance_performance`) keeps short bursts (an SSH
  # keystroke, an agent polling) at low clocks and ramps to full turbo only
  # for sustained load such as nix builds. Turbo stays on. Firmware power
  # limits (PL1 9 W via MMIO, PL2 20 W) are left as shipped: the 7 W chip
  # and small fan are sized for them.
  powerManagement.cpuFreqGovernor = "powersave";
  systemd.tmpfiles.rules = [
    "w /sys/devices/system/cpu/cpufreq/policy*/energy_performance_preference - - - - balance_power"
  ];

  # Keep the iwlwifi radio (AX201) out of power-save regardless of userspace.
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
    options iwlwifi power_save=0 uapsd_disable=1 bt_coex_active=0
    options iwlmvm power_scheme=1
  '';
}
