# desktop.nix - Workstation/laptop baseline (audio, BT, boot)
#
# Sets up:
# - Logitech wireless (Solaar), Bluetooth, PipeWire (replaces PulseAudio)
# - systemd-boot loader with firmware-selected console resolution
# - Quiet boot kernel params so the boot console stays clean
#
# Machines import chrome-policies.nix and bootvine.nix beside
# this one; profiles stay leaf (nixos/AGENTS.md).
{ ... }:
{
  hardware.logitech.wireless = {
    enable = true;
  };
  programs.solaar.enable = true;

  # Bug workaround: hid-parser 0.1.0 (a Solaar dependency) caps flit_core below
  # 4, but nixpkgs ships flit-core 4, so its wheel build fails and takes Solaar
  # and the udev rules with it. Same patch as upstream; remove once the locked
  # nixpkgs contains https://github.com/NixOS/nixpkgs/pull/607160.
  nixpkgs.overlays = [
    (_final: prev: {
      pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
        (_pyfinal: pyprev: {
          hid-parser = pyprev.hid-parser.overridePythonAttrs {
            postPatch = ''
              substituteInPlace pyproject.toml \
                --replace-fail "'flit_core >=3.2,<4'" "'flit_core'"
            '';
          };
        })
      ];
    })
  ];

  hardware.bluetooth.enable = true;
  services.pulseaudio.enable = false;
  programs.evolution.enable = false;

  boot.loader.systemd-boot.configurationLimit = 14;
  # `max` picks the firmware's largest GOP mode, which on a HiDPI panel
  # shrinks the fixed-size firmware glyph to ant-size. `auto` lets sd-boot
  # pick a sensibly-sized mode (override per-host with a specific index if
  # the auto pick is still off).
  boot.loader.systemd-boot.consoleMode = "auto";
  boot.loader.systemd-boot.editor = false;
  boot.loader.systemd-boot.enable = true;

  # Quiet boot: suppress kernel + udev chatter so it does not bleed onto
  # bootvine's console between initrd and the display manager. `quiet`
  # lowers the kernel printk level; `boot.consoleLogLevel = 3` below adds
  # `loglevel=3`, which keeps errors+ visible on real failures.
  # `udev.log_level=3` silences udev's own info spam.
  # `rd.systemd.show_status` and `rd.udev.log_level` cover the initrd side.
  # `vt.global_cursor_default` hides the TTY cursor. `fbcon=nodefer` binds
  # the framebuffer console immediately so there is no mid-boot takeover.
  boot.kernelParams = [
    "quiet"
    "rd.systemd.show_status=auto"
    "rd.udev.log_level=3"
    "udev.log_level=3"
    "vt.global_cursor_default=0"
    "fbcon=nodefer"
  ];
  boot.consoleLogLevel = 3;

  # Pipewire
  security.rtkit.enable = true;
  services.pipewire = {
    alsa.enable = true;
    audio.enable = true;
    enable = true;
    pulse.enable = true;
  };
}
