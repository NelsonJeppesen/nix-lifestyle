# Compose the desktop laptops: the shared categories plus GNOME and GUI apps.
{ ... }: {
  imports = [
    ./common.nix
    ./gnome
    ./gui
  ];
}
