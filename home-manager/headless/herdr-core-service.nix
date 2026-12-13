# Keep the herdr-core server up on the headless host from boot, without the
# herdr-app window or a login.
#
# hc starts the core on demand as transient user units it manages itself
# (hc-serve-*, hc-hold-*), so the core is not run directly here: that would
# race `hc server restart` and `hc update`, which spawn their own successor.
# Instead this unit holds an `hc events` stream open. Connecting starts the
# core if it is down; the stream ends when the core stops or restarts, and
# Restart=always reconnects, which starts a stopped core again within
# RestartSec. A deliberate `hc server stop` is therefore undone after 5 s;
# stop this unit first to keep the core down.
#
# The core captures the environment of whoever starts it and hands it to
# every terminal. Running through a zsh login shell gives terminals the same
# PATH (Nix profiles, ~/.local/bin) and Home Manager session variables an SSH
# login gets, so `hc run claude` finds claude.
#
# Needs `users.users.nelson.linger = true` on the system (headless-server.nix)
# so the user manager, and this unit, start at boot and outlive logout.
{
  config,
  lib,
  pkgs,
  ...
}:
{
  systemd.user.services.herdr-core-keepalive = {
    Unit = {
      Description = "Keep the herdr-core server running";
      # Never stop retrying; RestartSec already spaces attempts.
      StartLimitIntervalSec = 0;
    };
    Service = {
      ExecStart = "${lib.getExe config.programs.zsh.package} -lc 'exec ${lib.getExe' pkgs.herdr-core "hc"} events --json'";
      Restart = "always";
      RestartSec = 5;
      # The event stream is only a liveness tether; core logs go to
      # ~/.local/state/herdr-core/default/core.log.
      StandardOutput = "null";
    };
    Install.WantedBy = [ "default.target" ];
  };
}
