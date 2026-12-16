# Record every shell command Claude Code runs in Atuin's history, tagged as an
# agent's (author claude, kind agent), on every host with this module. Uses
# Atuin's own hook (`atuin hook claude-code`), registered for the same events
# `atuin setup --agent-history --agents claude-code` would add.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  settingsFile = "${config.home.homeDirectory}/.claude/settings.json";

  command = "${lib.getExe config.programs.atuin.package} hook claude-code";

  # Event -> matcher, as `atuin setup` writes them.
  events = {
    SessionStart = ".*";
    PreToolUse = "^Bash$";
    PostToolUse = "^Bash$";
    PostToolUseFailure = "^Bash$";
  };

  groups = builtins.toJSON (
    lib.mapAttrs (_: matcher: {
      inherit matcher;
      hooks = [
        {
          type = "command";
          inherit command;
        }
      ];
    }) events
  );
in
{
  # Merge the hooks into ~/.claude/settings.json in place rather than through
  # programs.claude-code.settings, which would make the file a read-only store
  # symlink. Any earlier `atuin hook claude-code` entry (an older generation's
  # store path, or one `atuin setup` added) is replaced; other keys and hooks
  # are kept. A missing file is created; an unreadable or non-JSON file is left
  # untouched with a warning. The write is skipped when it would not change the
  # file.
  home.activation.claudeAtuinHistoryHooks = lib.mkIf config.programs.atuin.enable (
    config.lib.dag.entryAfter [ "writeBoundary" ] ''
      settings="${settingsFile}"
      if [ -L "$settings" ]; then
        warnEcho "claude-atuin-history: $settings is a symlink; not adding hooks"
      elif [ -e "$settings" ] && ! ${lib.getExe pkgs.jq} empty "$settings" 2>/dev/null; then
        warnEcho "claude-atuin-history: $settings is not valid JSON; not adding hooks"
      elif [[ -v DRY_RUN ]]; then
        echo "Would add Atuin history hooks to $settings"
      else
        mkdir -p "${config.home.homeDirectory}/.claude"
        tmp="$(mktemp "${config.home.homeDirectory}/.claude/.settings.json.XXXXXX")"
        { cat "$settings" 2>/dev/null || echo '{}'; } \
          | ${lib.getExe pkgs.jq} --argjson groups ${lib.escapeShellArg groups} '
              def strip: map(.hooks |= map(select((.command // "") | endswith("atuin hook claude-code") | not)))
                         | map(select((.hooks | length) > 0));
              .hooks //= {}
              | reduce ($groups | keys[]) as $event
                  (.; .hooks[$event] = ((.hooks[$event] // []) | strip) + [$groups[$event]])
            ' >"$tmp"
        if [ -s "$tmp" ] && ! cmp -s "$tmp" "$settings"; then
          run install -m 644 "$tmp" "$settings"
        fi
        rm -f "$tmp"
      fi
    ''
  );
}
