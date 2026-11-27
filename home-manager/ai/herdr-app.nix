# Herdr: the herdr-app desktop window on the herdr-core backend (`hc`), which
# keeps terminals and agents alive when the window closes. Owns the keys, the
# ARC worktree flow (herdr-arc, herdr-arc-menu), the task handoff template and
# the herdr-app/hc agent skills. State lives in ~/.config/herdr-app and
# ~/.config/herdr-core.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # ARC worktrees, each in its own Space; see ./bin/herdr-arc.
  herdrArc = pkgs.callPackage ./bin/herdr-arc.nix { hmConfig = config; };

  # herdr-arc's actions as a picker; see ./bin/herdr-arc-menu.
  arcMenu = pkgs.writeShellApplication {
    name = "herdr-arc-menu";
    runtimeInputs = [
      herdrArc
      pkgs.herdr-desktop
      pkgs.fzf
      pkgs.jq
    ];
    text = builtins.readFile ./bin/herdr-arc-menu;
  };

  # Agent Skills for driving the window and hc, printed by the pinned binaries
  # with the frontmatter skill loaders need. Agents running inside herdr-app
  # read them to open tabs, start helpers and wait on them.
  skills = pkgs.runCommand "herdr-skills" { } ''
    skill() {
      mkdir -p $out/$1
      printf -- '---\nname: %s\ndescription: "%s"\n---\n\n' "$1" "$2" >$out/$1/SKILL.md
      "''${@:3}" >>$out/$1/SKILL.md
    }
    skill herdr-app \
      "Drive the person's Herdr window (herdr-app): inspect, show or arrange Spaces, tabs and panes. Use inside herdr-app (HC_TERMINAL_ID set)." \
      ${lib.getExe pkgs.herdr-desktop} --skill
    skill hc \
      "herdr-core's hc: run, read, message and wait on terminals and agents that stay alive, delegate to helper agents, run slow commands without blocking. Use inside herdr-app (HC_TERMINAL_ID set)." \
      ${lib.getExe' pkgs.herdr-core "hc"} --skill
  '';

  # Each skill under every agent's user skill folder: Claude Code, Codex
  # (~/.agents/skills) and OpenCode.
  skillLinks = lib.listToAttrs (
    lib.concatMap
      (
        dir:
        map (name: lib.nameValuePair "${dir}/${name}/SKILL.md" { source = "${skills}/${name}/SKILL.md"; }) [
          "herdr-app"
          "hc"
        ]
      )
      [
        ".claude/skills"
        ".agents/skills"
        ".config/opencode/skills"
      ]
  );

  # Nix strings have no \u escapes; JSON decodes the control characters.
  json = builtins.fromJSON;

  # A new tab at the focused terminal's folder, optionally running an agent.
  newTab = argv: {
    command = "tab.new";
    args = if argv == [ ] then { } else { inherit argv; };
  };

  # keys.json replaces herdr-app's defaults wholesale, so this is the full
  # map: herdr-app's shipped keys, with the direct ctrl-shift chords below
  # taking each chord they share. Shifted punctuation is bound under both
  # spellings (`ctrl-shift-[` and `ctrl-shift-{`), as herdr-app's own
  # defaults do.
  # Sections: `global`; `terminal` (a terminal has focus, wins over global);
  # `layout:<name>` while that layout shows.
  keys = {
    global = {
      # Tabs and Spaces.
      "ctrl-shift-left" = "tab.prev";
      "ctrl-shift-right" = "tab.next";
      "ctrl-shift-up" = "space.prev";
      "ctrl-shift-down" = "space.next";
      "ctrl-shift-n" = "space.new";
      "ctrl-shift-t" = "tab.new";

      # Agents.
      "ctrl-shift-[" = "agent.prev";
      "ctrl-shift-{" = "agent.prev";
      "ctrl-shift-]" = "agent.next";
      "ctrl-shift-}" = "agent.next";

      "ctrl-shift-b" = "layout.toggle:sidebar";

      # Panes: vim-direction focus, split, close, zoom.
      "ctrl-shift-h" = "pane.go:left";
      "ctrl-shift-j" = "pane.go:down";
      "ctrl-shift-k" = "pane.go:up";
      "ctrl-shift-l" = "pane.go:right";
      "ctrl-shift-enter" = "pane.split:right";
      "ctrl-shift-d" = "pane.split:down";
      "ctrl-shift-backspace" = "pane.close";
      "ctrl-shift-z" = "pane.zoom";

      # Launchers: a new tab at the focused terminal's folder.
      "ctrl-shift-y" = newTab [ "claude" ];
      "ctrl-shift-o" = newTab [ "opencode" ];
      "ctrl-shift-x" = newTab [ "codex" ];
      "ctrl-shift-s" = newTab [ ];

      # ARC: ctrl-shift-e the herdr-arc actions (new ticket, my open ticket,
      # open, close), ctrl-shift-w close this Space's worktree + ticket (else
      # pick one).
      "ctrl-shift-e" = newTab [ (lib.getExe arcMenu) ];
      "ctrl-shift-w" = newTab [
        (lib.getExe arcMenu)
        "close"
      ];

      # herdr-app actions whose default chord is taken above.
      "ctrl-shift-m" = "layout.switch"; # default ctrl-shift-l
      "ctrl-shift-i" = "mod.open:picker"; # default ctrl-shift-k
      "ctrl-shift-delete" = "tab.close"; # default ctrl-shift-w

      # herdr-app's other shipped keys.
      "ctrl-shift-p" = "app.palette";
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
  };
in
{
  home.packages = [
    # Desktop window; launch "Herdr" from the GNOME app grid or `herdr-app`.
    pkgs.herdr-desktop
    # `hc`: herdr-core's CLI, for agents and scripts. herdr-app embeds its
    # own copy of the same release.
    pkgs.herdr-core
    herdrArc # ARC worktree commands, including Jira-only recovery
    arcMenu
  ];

  # `ws`: a new Space at ~/source.
  programs.zsh.shellAliases.ws = "herdr-app do space.new --name source --folder ~/source";

  home.file = skillLinks // {
    # Copy into each worktree's private Git directory to record task ownership.
    ".config/herdr-app/worktree-handoff.md".source = ./dotfiles/worktree-handoff.md;
  };

  # herdr-app reloads keys.json live. force: herdr-app wrote its own copy on
  # first start, and Home Manager takes the path over.
  xdg.configFile."herdr-app/keys.json" = {
    source = (pkgs.formats.json { }).generate "herdr-app-keys.json" keys;
    force = true;
  };
}
