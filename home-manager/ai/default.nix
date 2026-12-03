# Compose the AI tool modules: Claude Code, Codex, Herdr, and the shared MCP catalogue.
{ ... }: {
  imports = [
    ./claude-code.nix
    ./codex.nix
    ./herdr-app.nix
    ./mcp.nix
    ./packages.nix
  ];
}
