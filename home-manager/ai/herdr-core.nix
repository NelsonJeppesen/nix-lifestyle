# herdr-core: the Herdr backend and its `hc` CLI, which run programs and coding
# agents in terminals that stay alive. Agents and scripts use `hc` with or
# without the herdr-app window (gui/herdr-app.nix); the core starts itself on
# the first `hc` call as transient systemd user units (hc-serve-*, hc-hold-*).
{
  lib,
  pkgs,
  ...
}:
let
  # Agent Skill for hc, printed by the pinned binary with the frontmatter skill
  # loaders need. Agents read it to start helpers and wait on them.
  skill = pkgs.runCommand "hc-skill" { } ''
    printf -- '---\nname: %s\ndescription: "%s"\n---\n\n' hc \
      "herdr-core's hc: run, read, message and wait on terminals and agents that stay alive, delegate to helper agents, run slow commands without blocking. Use inside herdr-app (HC_TERMINAL_ID set)." \
      >$out
    ${lib.getExe' pkgs.herdr-core "hc"} --skill >>$out
  '';
in
{
  # `hc` and `herdr-core`. herdr-app embeds its own copy of the same release.
  home.packages = [ pkgs.herdr-core ];

  # Claude Code and Codex (~/.agents/skills) user skill folders.
  home.file.".claude/skills/hc/SKILL.md".source = skill;
  home.file.".agents/skills/hc/SKILL.md".source = skill;
}
