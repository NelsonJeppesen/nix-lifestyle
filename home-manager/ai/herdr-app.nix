# Herdr 2: the herdr-app desktop window on the herdr-core backend, installed
# beside the Herdr TUI (herdr.nix). The two keep separate servers and state
# (~/.config/herdr for the TUI; ~/.config/herdr-app and ~/.config/herdr-core
# here), so Spaces and agents in one do not appear in the other.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # The herdr-plus ARC quick actions, for herdr-app; see ./bin/herdr-arc-menu.
  arcMenu = pkgs.writeShellApplication {
    name = "herdr-arc-menu";
    runtimeInputs = [
      (pkgs.callPackage ./bin/herdr-arc.nix { hmConfig = config; })
      pkgs.herdr-desktop
      pkgs.fzf
      pkgs.jq
    ];
    text = builtins.readFile ./bin/herdr-arc-menu;
  };

  # A new tab at the focused terminal's folder, optionally running an agent;
  # the TUI's launcher keys do the same through herdr-new-tab.
  # Nix strings have no \u escapes; JSON decodes the control characters.
  json = builtins.fromJSON;

  newTab = argv: {
    command = "tab.new";
    args = if argv == [ ] then { } else { inherit argv; };
  };

  # keys.json replaces herdr-app's defaults wholesale, so this is the full
  # map: herdr-app's shipped keys, with the TUI's (herdr.nix [keys]) taking
  # each chord they share. Shifted punctuation is bound under both spellings
  # (`ctrl-shift-[` and `ctrl-shift-{`), as herdr-app's own defaults do.
  # Sections: `global`; `terminal` (a terminal has focus, wins over global);
  # `layout:<name>` while that layout shows.
  keys = {
    global = {
      # Tabs and Spaces, as in the TUI.
      "ctrl-shift-left" = "tab.prev";
      "ctrl-shift-right" = "tab.next";
      "ctrl-shift-up" = "space.prev";
      "ctrl-shift-down" = "space.next";
      "ctrl-shift-n" = "space.new";
      "ctrl-shift-t" = "tab.new";

      # Agents, as in the TUI.
      "ctrl-shift-[" = "agent.prev";
      "ctrl-shift-{" = "agent.prev";
      "ctrl-shift-]" = "agent.next";
      "ctrl-shift-}" = "agent.next";

      "ctrl-shift-b" = "layout.toggle:sidebar";

      # Panes, as in the TUI: vim-direction focus, split, close, zoom.
      "ctrl-shift-h" = "pane.go:left";
      "ctrl-shift-j" = "pane.go:down";
      "ctrl-shift-k" = "pane.go:up";
      "ctrl-shift-l" = "pane.go:right";
      "ctrl-shift-enter" = "pane.split:right";
      "ctrl-shift-d" = "pane.split:down";
      "ctrl-shift-backspace" = "pane.close";
      "ctrl-shift-z" = "pane.zoom";

      # Launchers, as in the TUI: a new tab at the focused terminal's folder.
      "ctrl-shift-y" = newTab [ "claude" ];
      "ctrl-shift-o" = newTab [ "opencode" ];
      "ctrl-shift-x" = newTab [ "codex" ];
      "ctrl-shift-p" = newTab [ "pi" ];
      "ctrl-shift-s" = newTab [ ];

      # ARC, as in the TUI: ctrl-shift-e the herdr-plus ARC actions (new
      # ticket, my open ticket, open, close), ctrl-shift-w close this Space's
      # worktree + ticket (else pick one).
      "ctrl-shift-e" = newTab [ (lib.getExe arcMenu) ];
      "ctrl-shift-w" = newTab [
        (lib.getExe arcMenu)
        "close"
      ];

      # herdr-app actions whose default chord the TUI uses above.
      "ctrl-shift-space" = "app.palette"; # default ctrl-shift-p
      "ctrl-shift-m" = "layout.switch"; # default ctrl-shift-l; Rig views (`desk app`)
      "ctrl-shift-i" = "mod.open:picker"; # default ctrl-shift-k
      "ctrl-shift-delete" = "tab.close"; # default ctrl-shift-w

      # herdr-app defaults with no TUI counterpart.
      "alt-1" = "space.select:1";
      "alt-2" = "space.select:2";
      "alt-3" = "space.select:3";
      "alt-4" = "space.select:4";
      "alt-5" = "space.select:5";
      "alt-6" = "space.select:6";
      "alt-7" = "space.select:7";
      "alt-8" = "space.select:8";
      "alt-9" = "space.select:9";
      "ctrl-1" = "tab.select:1";
      "ctrl-2" = "tab.select:2";
      "ctrl-3" = "tab.select:3";
      "ctrl-4" = "tab.select:4";
      "ctrl-5" = "tab.select:5";
      "ctrl-6" = "tab.select:6";
      "ctrl-7" = "tab.select:7";
      "ctrl-8" = "tab.select:8";
      "ctrl-9" = "tab.select:9";
      "alt-h" = "pane.go:left";
      "alt-j" = "pane.go:down";
      "alt-k" = "pane.go:up";
      "alt-l" = "pane.go:right";
      "alt-left" = "pane.go:left";
      "alt-right" = "pane.go:right";
      "alt-shift-h" = "pane.swap:left";
      "alt-shift-j" = "pane.swap:down";
      "alt-shift-k" = "pane.swap:up";
      "alt-shift-l" = "pane.swap:right";
      "alt-up" = "agent.prev";
      "alt-down" = "agent.next";
      "alt-[" = "tab.prev";
      "alt-]" = "tab.next";
      "ctrl-tab" = "tab.next";
      "ctrl-shift-tab" = "tab.prev";
      "ctrl-pageup" = "tab.prev";
      "ctrl-pagedown" = "tab.next";
      "ctrl-shift-pageup" = "space.prev";
      "ctrl-shift-pagedown" = "space.next";
      "ctrl-+" = "app.zoom_in";
      "ctrl-=" = "app.zoom_in";
      "ctrl--" = "app.zoom_out";
      "ctrl-0" = "app.zoom_reset";
      "ctrl-?" = "app.help";
      "ctrl-shift-/" = "app.help";
      "ctrl-shift-?" = "app.help";
      "ctrl-," = "app.settings";
      "f2" = "tab.rename";
      "shift-f2" = "space.rename";
    };

    # herdr-app's shipped terminal keys, unchanged.
    terminal = {
      "ctrl-backspace" = json ''"send:\u0017"'';
      "ctrl-left" = json ''"send:\u001bb"'';
      "ctrl-right" = json ''"send:\u001bf"'';
      "ctrl-shift-c" = "terminal.copy";
      "ctrl-shift-v" = "terminal.paste";
      "ctrl-shift-f" = "terminal.search";
      "ctrl-v" = "terminal.paste_image";
      "ctrl-insert" = "terminal.copy";
      "shift-insert" = "terminal.paste";
    };

    # OpenRig's Rig views (`desk app`): move between the view's seat cells.
    "layout:rig" = {
      "alt-left" = "rig-strip.left";
      "alt-right" = "rig-strip.right";
      "alt-up" = "rig-strip.up";
      "alt-down" = "rig-strip.down";
    };
  };
in
{
  home.packages = [
    # Desktop window; launch "Herdr" from the GNOME app grid or `herdr-app`.
    pkgs.herdr-desktop
    # `hc`: herdr-core's CLI. herdr-app embeds its own copy of the same
    # release; OpenRig's daemon needs it on PATH to open Rig views there
    # (`desk app`).
    pkgs.herdr-core
    arcMenu
  ];

  # herdr-app reloads keys.json live. force: herdr-app wrote its own copy on
  # first start, and Home Manager takes the path over.
  xdg.configFile."herdr-app/keys.json" = {
    source = (pkgs.formats.json { }).generate "herdr-app-keys.json" keys;
    force = true;
  };
}
