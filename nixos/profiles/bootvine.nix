# bootvine.nix - Boot console: live dependency tree of systemd jobs.
#
# bootvine starts in the (systemd) initrd on tty12, switches the console
# to it, and hands it back once GDM takes over its VT or the default
# target is reached; it returns for shutdown. It also answers passphrase
# prompts, so the LUKS fallback when TPM2 unlock fails is shown on its
# screen rather than typed blind.
{ ... }:
{
  services.bootvine.enable = true;
}
