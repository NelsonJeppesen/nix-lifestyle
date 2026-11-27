# Compose AI tools; commented imports are optional features, not installed services.
{ ... }: {
  imports = [
    ./agent-deck.nix
    ./claude-code.nix
    ./codex.nix
    ./herdr-app.nix
    ./mcp.nix
    ./microsoft-365.nix
    ./opencode.nix
    # ./openrig.nix
    # ./openrig-desk.nix
    # ./paperclip.nix
    # ./pi.nix
    # ./ralph.nix
    ./packages.nix
    ./secrets.nix
    ./files.nix
  ];
}
