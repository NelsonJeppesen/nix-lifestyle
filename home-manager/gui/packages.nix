# Install standalone graphical apps and shared terminal icon fonts.
{ pkgs, ... }: {
  home.packages = [
    # pkgs.mindustry
    pkgs.nerd-fonts.symbols-only # Terminal icons
    pkgs.fira-code # Terminal and UI font (herdr-app)
    pkgs._1password-gui # Password manager
    #pkgs.libreoffice
    # pkgs.onlyoffice-desktopeditors # Office suite (Microsoft-compatible)
    pkgs.spotify # Music streaming
    #pkgs.fractal # Matrix chat client
    #pkgs.google-chrome
    pkgs.zoom-us # Video conferencing
    # pkgs.telegram-desktop
  ];
}
