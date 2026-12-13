# Share the enabled MCP server catalogue across Home Manager-managed agent clients.
{
  lib,
  pkgs,
  ...
}:
let
  # Map GITHUB_TOKEN to GITHUB_PERSONAL_ACCESS_TOKEN.
  githubMcpServer = pkgs.writeShellApplication {
    name = "github-mcp-server-hm";
    runtimeInputs = [ pkgs.github-mcp-server ];
    text = ''
      export GITHUB_PERSONAL_ACCESS_TOKEN="''${GITHUB_PERSONAL_ACCESS_TOKEN:-''${GITHUB_TOKEN:-}}"
      exec github-mcp-server "$@"
    '';
  };

in
{
  programs.mcp = {
    enable = true;

    servers = {
      # GitHub repos, PRs, issues, and actions. Token via the wrapper above.
      github = {
        command = lib.getExe githubMcpServer;
        args = [ "stdio" ];
        enabled = true;
      };

      # Leave disabled servers commented to keep Claude settings writable.
      # k8s.command = lib.getExe pkgs.mcp-k8s-go;
      # Terraform registry search; repos that need it declare it in .mcp.json.
      # terraform = {
      #   command = lib.getExe pkgs.terraform-mcp-server;
      #   args = [ "stdio" ];
      # };
    };
  };

  # Install the MCP server binaries so they can also be invoked from a shell,
  # and so a server toggled `enabled = true` resolves without a rebuild race.
  home.packages = [
    githubMcpServer
    pkgs.github-mcp-server
    pkgs.mcp-k8s-go
    pkgs.terraform-mcp-server
  ];
}
