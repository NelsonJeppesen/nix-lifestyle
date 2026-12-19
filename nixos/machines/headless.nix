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
{ lib, pkgs, ... }:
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

  # Network: wired only. A USB 1 GbE adapter (Realtek r8152) carries all
  # traffic, LAN and Tailscale; NetworkManager brings it up with DHCP
  # ("Wired connection 1"). The interface name follows the USB port
  # (enp0s13f0u1 today), so moving the adapter renames it; NetworkManager's
  # automatic wired profile follows it either way.
  networking.networkmanager.enable = true;

  # Only SSH (22/tcp) and mDNS (5353/udp) are open on the LAN. Everything else
  # is reachable over the trusted tailscale0 interface. The shared networking
  # profile's KDE/Spotify Connect ranges are cleared.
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
  # new connection profile cannot turn it off. LLMNR (5355) is the Windows-only
  # legacy equivalent and stays off.
  services.resolved.settings.Resolve = {
    MulticastDNS = "yes";
    LLMNR = "no";
  };
  networking.networkmanager.connectionConfig."connection.mdns" = 2;

  # Radios off. Bluetooth's drivers never load. The Wi-Fi card (AX201) keeps
  # its driver so it can sit in its low-power state (with no driver, nothing
  # powers it down), but its radio is soft-blocked at boot and NetworkManager
  # leaves it alone, so it never scans or joins. wpa_supplicant (NM's Wi-Fi
  # helper) is masked. To use Wi-Fi again: drop the `wifi-off` service, the
  # unmanaged entry and the mask, then rebuild.
  boot.blacklistedKernelModules = [
    "btusb"
    "bluetooth"
  ];
  networking.networkmanager.unmanaged = [ "type:wifi" ];
  systemd.services.wpa_supplicant.enable = false;
  systemd.services.wifi-off = {
    description = "Soft-block the Wi-Fi radio";
    wantedBy = [ "multi-user.target" ];
    after = [
      "systemd-rfkill.service"
      "NetworkManager.service"
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.util-linux}/bin/rfkill block wlan";
    };
  };

  # CPU: intel_pstate (HWP) with the powersave governor idles at 400 MHz and
  # turbos to 4.0 GHz on demand. EPP `balance_performance` (the kernel's AC
  # default) ramps to full turbo quickly for agent and build bursts; idle
  # power is set by C-states, not EPP, so it stays low. Turbo stays on.
  # Firmware power limits (PL1 9 W via MMIO, PL2 20 W) are left as shipped:
  # the 7 W chip and small fan are sized for them.
  powerManagement.cpuFreqGovernor = "powersave";
  systemd.tmpfiles.rules = [
    "w /sys/devices/system/cpu/cpufreq/policy*/energy_performance_preference - - - - balance_performance"
  ];

  # Idle power: let PCIe links (NVMe, iGPU, USB controller) use their deepest
  # ASPM states. If the firmware forbids ASPM, the kernel ignores this.
  boot.kernelParams = [ "pcie_aspm.policy=powersupersave" ];

  # Memory: 16 GB RAM; agents and builds push 3-4 GB into swap. zram
  # compresses about 3.5:1 here, so a zram device the size of RAM costs
  # little, and swapping to it is cheaper than dropping page cache.
  # swappiness 180 and page-cluster 0 are the kernel's suggested values for
  # zram-only swap (Documentation/admin-guide/sysctl/vm.rst).
  zramSwap.memoryPercent = 100;
  boot.kernel.sysctl = {
    "vm.swappiness" = 180;
    "vm.page-cluster" = 0;
  };
}
