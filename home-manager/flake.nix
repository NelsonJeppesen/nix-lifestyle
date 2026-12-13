# User-layer dependency boundary. This flake intentionally pins nixpkgs
# independently of nixos/flake.nix; updates and rollback can differ by layer.
{
  description = "Home Manager configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    # Nix modules share this layer's package set to avoid duplicate evaluations.
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nvf = {
      url = "github:NotAShelf/nvf";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Source-only inputs are packaged/configured by the consuming feature module.
    # Exact revisions and integrity hashes are recorded in flake.lock.
    gitalias = {
      url = "github:GitAlias/gitalias";
      flake = false;
    };

    # The notification extension's review branch supplies its Nix package.
    gnome-github-notifications-redux = {
      url = "github:NelsonJeppesen/gnome-github-notifications-redux/review-01";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      nvf,
      agenix,
      gitalias,
      nix-index-database,
      gnome-github-notifications-redux,
      ...
    }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };

      # One Home Manager configuration for user nelson from a top-level
      # composition: home.nix (desktop laptops) or home-headless.nix.
      mkHome =
        composition:
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;

          modules = [
            composition # User modules
            nvf.homeManagerModules.default # Neovim
            agenix.homeManagerModules.default # Secrets
            nix-index-database.homeModules.nix-index # Package index
          ];

          # Pass external sources explicitly; feature modules must not fetch
          # independent copies during evaluation.
          extraSpecialArgs = {
            inherit
              nvf
              agenix
              gitalias
              nix-index-database
              gnome-github-notifications-redux
              ;
          };
        };
    in
    {
      # `nelson@<hostname>` takes precedence over `nelson` in home-manager,
      # nh and the update script, so each host selects its output by name.
      homeConfigurations = {
        # Desktop laptops (GNOME, GUI apps).
        "nelson" = mkHome ./home.nix;
        # Always-on, no-GUI host (nixos/machines/headless.nix).
        "nelson@headless" = mkHome ./home-headless.nix;
      };
    };
}
