# headless-server.nix - Always-on, no-GUI host reached over SSH.
#
# - Boots to multi-user.target; no display manager or desktop session.
# - Never sleeps: lid close, suspend/hibernate keys and idle are ignored, and
#   every sleep target is disabled, so neither logind nor a stray
#   `systemctl suspend` can take the host offline.
# - Blanks the local panel one minute after boot; the console wakes on a key.
# - OpenSSH accepts only public keys for nelson; root login is refused.
# - Lingers nelson's systemd user manager so user services (herdr-core) start
#   at boot and survive logout.
# - Recovers unattended: a hardware watchdog reboots a hung kernel, systemd-oomd
#   kills a runaway user process (e.g. an agent's build) before the whole
#   host thrashes, and the journal is capped.
# - TCP uses BBR with fq pacing, which holds throughput and latency better than
#   CUBIC on a lossy Wi-Fi uplink.
#
# Desktop daemons the laptop profiles enable (keyd, fwupd, upower) are forced
# off because nothing here uses them.
{ lib, pkgs, ... }:
{
  systemd.defaultUnit = "multi-user.target";

  # The kernel must ping /dev/watchdog every RuntimeWatchdogSec or the
  # hardware resets the machine; RebootWatchdogSec bounds a stuck reboot.
  systemd.settings.Manager = {
    RuntimeWatchdogSec = "30s";
    RebootWatchdogSec = "2min";
  };

  # Act on user slices too, so one memory-hungry agent session is killed
  # instead of the SSH session or herdr-core.
  systemd.oomd.enableUserSlices = true;

  services.journald.settings.Journal.SystemMaxUse = "1G";

  # Log NVMe health (wear, media errors, temperature) to the journal.
  services.smartd.enable = true;

  boot.kernelModules = [ "tcp_bbr" ];
  boot.kernel.sysctl = {
    "net.core.default_qdisc" = "fq";
    "net.ipv4.tcp_congestion_control" = "bbr";
  };

  services = {
    fwupd.enable = lib.mkForce false;
    keyd.enable = lib.mkForce false;
    upower.enable = lib.mkForce false;
    xserver.enable = lib.mkForce false;

    logind.settings.Login = {
      HandleLidSwitch = "ignore";
      HandleLidSwitchDocked = "ignore";
      HandleLidSwitchExternalPower = "ignore";
      HandleSuspendKey = "ignore";
      HandleHibernateKey = "ignore";
      IdleAction = "ignore";
    };

    openssh = {
      enable = true;
      # Port 22 is opened per machine (LAN rule); tailscale0 is trusted.
      openFirewall = false;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "no";
        AllowUsers = [ "nelson" ];
      };
    };
  };

  # Refuse sleep at the systemd level as well as in logind: a disabled target
  # cannot be started by any caller.
  systemd.targets =
    lib.genAttrs
      [
        "sleep"
        "suspend"
        "hibernate"
        "hybrid-sleep"
        "suspend-then-hibernate"
      ]
      (_: {
        enable = false;
      });
  systemd.sleep.settings.Sleep = {
    AllowSuspend = "no";
    AllowHibernation = "no";
    AllowHybridSleep = "no";
    AllowSuspendThenHibernate = "no";
  };

  # Public half of nelson's ed25519 key from the 2025 laptop (~/.ssh/id_ed25519.pub).
  users.users.nelson = {
    linger = true;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGXCxOtyuxSM3W1bY38x9GxuCFSe9VsN6NpamKxboJAW"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINHhwY2dNQ95R9d4I3eU+6170WEvc2alHWWJFtcEfRav herdr-mobile"
    ];
  };

  # Blank the laptop panel when it is only being used as a remote server.
  # `-powerdown` is the panel's DPMS standby, not system sleep.
  systemd.services.console-blank = {
    description = "Blank the local console";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.util-linux}/bin/setterm -blank 1 -powerdown 1";
      TTYPath = "/dev/console";
      StandardOutput = "tty";
    };
    environment.TERM = "linux";
  };
}
