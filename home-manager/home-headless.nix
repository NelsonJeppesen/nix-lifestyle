# Compose the always-on, no-GUI host: the shared categories plus its services.
{ ... }: {
  imports = [
    ./common.nix
    ./headless
  ];
}
