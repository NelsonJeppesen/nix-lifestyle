# The "desk" OpenRig team: a lead above Herdr that tracks every Jira task
# worktree and its agent, plus a Claude Code reviewer. Nothing starts at login;
# `desk up` launches or resumes the rig and `desk` alone prints the snapshot.
{
  config,
  lib,
  pkgs,
  openrig,
  ...
}:
let
  openrigPackage = pkgs.callPackage ./openrig/package.nix { inherit openrig; };
  arcPortfolio = pkgs.callPackage ./bin/arc-portfolio.nix { };
  # The lead runs herdr-arc (rig.yaml, agents/lead/guidance/role.md) to open,
  # list and close ARC worktrees. People use herdr-app's own ARC dialog
  # (Ctrl-Shift-E, ~/.config/herdr-app/mods/jira) for the same flow.
  herdrArc = pkgs.callPackage ./bin/herdr-arc.nix { hmConfig = config; };

  # Agent specs import OpenRig's shared skill and plugin pool from the same
  # pinned package the CLI runs, so the two never drift apart.
  deskSpec = pkgs.runCommand "openrig-desk-spec" { } ''
    cp -r ${./openrig-desk} $out
    chmod -R u+w $out
    for spec in $out/agents/*/agent.yaml; do
      substituteInPlace "$spec" --replace-fail '@openrig_shared@' \
        '${openrigPackage}/lib/node_modules/@openrig/cli/daemon/specs/agents/shared'
    done
  '';

  specDir = "${config.xdg.configHome}/openrig/desk";
  # The seats' working folder holds only what OpenRig projects for them
  # (CLAUDE.md blocks, .claude/settings.local.json), never a repository.
  workDir = "${config.home.homeDirectory}/source/desk";

  desk = pkgs.writeShellApplication {
    name = "desk";
    runtimeInputs = [
      arcPortfolio
      pkgs.jq
    ];
    text = ''
      rig=${lib.getExe' openrigPackage "rig"}
      case "''${1:-}" in
        "") exec arc-portfolio ;;
        up)
          # A recorded rig resumes its seats and conversations; only the
          # first launch reads the spec.
          # Start the daemon first: without it the rig looks absent, and a
          # fresh `rig up` from the spec replaces a stopped rig's record.
          # --no-kernel: the desk lead is the operator here, so OpenRig's own
          # two-seat kernel would only spend memory and tokens.
          mkdir -p ${workDir}
          "$rig" ps --json >/dev/null 2>&1 || "$rig" daemon start --no-kernel
          # A running rig only needs its view: restoring one with live
          # sessions is refused (HTTP 409).
          status="$("$rig" ps --json --fields rigName,status |
            jq -r 'first(.entries[] | select(.rigName == "desk") | .status) // "absent"')"
          case "$status" in
            running) ;;
            absent) "$rig" up ${specDir}/rig.yaml --cwd ${workDir} ;;
            *) "$rig" up desk --existing ;;
          esac
          exec "$rig" terminal open desk --provider herdr
          ;;
        open) exec "$rig" terminal open desk --provider herdr ;;
        # Run from a terminal inside the herdr-app window (herdr-app.nix).
        app) exec "$rig" terminal open desk --provider herdr-app ;;
        down) exec "$rig" down desk ;;
        # Seats reread their recorded permission rules only at launch.
        restart)
          "$rig" down desk
          exec "$0" up
          ;;
        *)
          cat >&2 <<'EOF'
      usage: desk          snapshot of task worktrees and Herdr agents
             desk up       start or resume the desk rig and show it in Herdr
             desk open     show the running rig in a new Herdr Space
             desk app      show it as a Rig view in herdr-app (run inside herdr-app)
             desk down     stop the rig's seats (conversations are kept)
             desk restart  down, then up: applies changed seat permissions
      EOF
          exit 2
          ;;
      esac
    '';
  };
in
{
  home.packages = [
    arcPortfolio
    desk
    herdrArc # ARC worktree commands for the desk lead, including Jira-only recovery
  ];

  xdg.configFile."openrig/desk".source = deskSpec;
}
