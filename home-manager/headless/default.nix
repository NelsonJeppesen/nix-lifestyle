# Compose services that only the always-on, no-GUI host runs.
{ ... }: {
  imports = [
    ./herdr-core-service.nix
  ];
}
