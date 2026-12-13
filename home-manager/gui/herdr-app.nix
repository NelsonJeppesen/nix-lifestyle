# Herdr desktop window (herdr-app) on the herdr-core backend, which keeps
# terminals and agents alive when the window closes. This installs the window
# and its herdr-app agent skill; `hc` and its skill come from ai/herdr-core.nix.
#
# Everything about the window itself lives in ~/.config/herdr-app as plain,
# live-reloaded files, not here: keys.json, the herdr-jira layout, the jira
# mod (ARC sidebar, board, Closeout, and the ARC dialog on Ctrl-Shift-E /
# Ctrl-Shift-W), the flock bar, and
# worktree-handoff.md. State lives in ~/.config/herdr-app and ~/.config/herdr-core.
{
  lib,
  pkgs,
  ...
}:
let
  # Agent Skill for driving the window, printed by the pinned binary with the
  # frontmatter skill loaders need. Agents running inside herdr-app read it to
  # open tabs and arrange panes.
  skill = pkgs.runCommand "herdr-app-skill" { } ''
    printf -- '---\nname: %s\ndescription: "%s"\n---\n\n' herdr-app \
      "Drive the person's Herdr window (herdr-app): inspect, show or arrange Spaces, tabs and panes. Use inside herdr-app (HC_TERMINAL_ID set)." \
      >$out
    ${lib.getExe pkgs.herdr-desktop} --skill >>$out
  '';
in
{
  # Desktop window; launch "Herdr" from the GNOME app grid or `herdr-app`.
  home.packages = [ pkgs.herdr-desktop ];

  # Claude Code and Codex (~/.agents/skills) user skill folders.
  home.file.".claude/skills/herdr-app/SKILL.md".source = skill;
  home.file.".agents/skills/herdr-app/SKILL.md".source = skill;
}
