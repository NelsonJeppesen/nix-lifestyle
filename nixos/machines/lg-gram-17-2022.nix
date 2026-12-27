# LG Gram 17 2022 (Intel 12th Gen, Alder Lake-P)
#
# Same profile set as lg-gram-pro-17-2025, without that machine's Arrow Lake
# GPU, i8042 and audio-DSP workarounds.
{ ... }:
{
  # Compatibility defaults for stateful services; do not bump during upgrades.
  system.stateVersion = "23.05";

  # Installation target. Verify the physical disk and replace this with its
  # /dev/disk/by-id identity on this host before any destructive install.
  # Ordinary rebuilds mount by partition label and do not use this path.
  disko.devices.disk.vdb.device = "/dev/nvme0n1";

  imports = [
    ../profiles/chrome-policies.nix
    ../profiles/desktop.nix
    ../profiles/gnome.nix
    ../profiles/intel.nix
    ../profiles/keychron.nix
    ../profiles/laptop_power.nix
    ../profiles/lg_gram_common.nix
    ../profiles/networking.nix
    ../profiles/nix-ld.nix
    ../profiles/bootvine.nix
    ../profiles/s3fs.nix
    ../profiles/storage-maintenance.nix
    ../profiles/scanner.nix
    ../profiles/tailscale.nix
    ../profiles/wifi.nix
    ../profiles/x86_64.nix
  ];

  # Workaround for a firmware GPE storm that keeps a CPU core busy. Remove if
  # gpe6E stays quiet without it:
  #   grep -v '   0$' /sys/firmware/acpi/interrupts/gpe*
  boot.kernelParams = [ "acpi_mask_gpe=0x6e" ];

  # GPU: i915 binds the Alder Lake iGPU natively, so no force_probe is needed.
  boot.initrd.kernelModules = [ "i915" ];

  # Disable Intel Wi-Fi power saving for link reliability. iwlmvm settings
  # apply only when that op-mode is loaded.
  boot.extraModprobeConfig = ''
    options iwlwifi power_save=0 uapsd_disable=1
    options iwlmvm power_scheme=1
  '';
}
