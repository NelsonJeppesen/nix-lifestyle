# Used by openrig-desk.nix: the desk lead runs herdr-arc. People use herdr-app's
# ARC dialog (~/.config/herdr-app/mods/jira), which follows the same flow.
# hmConfig is the Home Manager config: the Claude Code and mise packages and
# the Atlassian MCP URL come from the modules that own them. systemd and
# util-linux carry systemd-cat and setsid for the detached `new` and logging.
# herdr-desktop drives the Spaces; libnotify reports the detached `new`.
{
  hmConfig,
  writeShellApplication,
  git,
  coreutils,
  findutils,
  gawk,
  gnugrep,
  gnused,
  herdr-desktop,
  jq,
  libnotify,
  systemd,
  util-linux,
}:
writeShellApplication {
  name = "herdr-arc";
  runtimeInputs = [
    hmConfig.programs.claude-code.finalPackage
    hmConfig.programs.mise.package
    git
    coreutils
    findutils
    gawk
    gnugrep
    gnused
    herdr-desktop
    jq
    libnotify
    systemd
    util-linux
  ];
  text = ''
    ATLASSIAN_MCP_URL=${hmConfig.programs.mcp.servers.atlassian.url}
  ''
  + builtins.readFile ./herdr-arc;
}
