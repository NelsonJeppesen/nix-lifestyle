# Compose the categories shared by every host: shell, editor, agents, identity.
{ ... }: {
  imports = [
    ./cli
    ./neovim
    ./ai
    ./other.nix
  ];
}
