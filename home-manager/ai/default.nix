# Compose the AI tool modules: Claude Code, Codex, herdr-core (hc), and the shared MCP catalogue.
{ ... }: {
  imports = [
    ./claude-atuin-history.nix
    ./claude-code.nix
    ./codex.nix
    ./herdr-core.nix
    ./mcp.nix
    ./packages.nix
  ];
}
