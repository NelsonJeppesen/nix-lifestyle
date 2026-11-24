# Read-only snapshot of task worktrees and Herdr agents; see ./arc-portfolio.
{
  writeShellApplication,
  coreutils,
  direnv,
  gh,
  git,
  gnused,
  herdr,
  jq,
  util-linux,
}:
writeShellApplication {
  name = "arc-portfolio";
  runtimeInputs = [
    coreutils # timeout
    direnv # loads the GitHub token from ~/source/.envrc
    gh
    git
    gnused
    herdr
    jq
    util-linux # column
  ];
  text = builtins.readFile ./arc-portfolio;
}
