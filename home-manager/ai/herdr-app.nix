# Herdr: the herdr-app desktop window on the herdr-core backend (`hc`), which
# keeps terminals and agents alive when the window closes. This installs the
# two programs and the herdr-app/hc agent skills; nothing else.
#
# Everything about the window itself lives in ~/.config/herdr-app as plain,
# live-reloaded files, not here: keys.json, the herdr-jira layout, the jira
# mod (ARC sidebar, board, Closeout, and the ARC dialog on Ctrl-Shift-E /
# Ctrl-Shift-W that replaced herdr-arc-menu), the flock bar, and
# worktree-handoff.md. State lives in ~/.config/herdr-app and ~/.config/herdr-core.
{
  lib,
  pkgs,
  ...
}:
let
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
in
{
  home.packages = [
    # Desktop window; launch "Herdr" from the GNOME app grid or `herdr-app`.
    pkgs.herdr-desktop
    # `hc`: herdr-core's CLI, for agents and scripts. herdr-app embeds its
    # own copy of the same release.
    pkgs.herdr-core
  ];

  home.file = skillLinks;
}
