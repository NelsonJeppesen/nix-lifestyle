# Herdr 2: the herdr-app desktop window on the herdr-core backend, installed
# beside the Herdr TUI (herdr.nix). The two keep separate servers and state
# (~/.config/herdr for the TUI; ~/.config/herdr-app and ~/.config/herdr-core
# here), so Spaces and agents in one do not appear in the other.
{ pkgs, ... }:
{
  home.packages = [
    # Desktop window; launch "Herdr" from the GNOME app grid or `herdr-app`.
    pkgs.herdr-desktop
    # `hc`: herdr-core's CLI. herdr-app embeds its own copy of the same
    # release; OpenRig's daemon needs it on PATH to open Rig views there
    # (`desk app`).
    pkgs.herdr-core
  ];
}
