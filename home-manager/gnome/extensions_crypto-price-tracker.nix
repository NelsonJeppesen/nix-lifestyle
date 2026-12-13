# Show selected market pairs through the extension's CoinGecko backend.
{ pkgs, ... }: {
  dconf.settings = {
    "org/gnome/shell/extensions/crypto-tracker" =
      let
        # Coingecko rather than the Binance default: Binance's API refuses US
        # traffic. Coingecko is queried by coin id, not ticker; the id field
        # is any stable string (the extension generates one if missing and
        # writes it back, which would fight the managed value).
        mkCoin =
          {
            symbol,
            coingecko_id,
          }:
          {
            id = symbol;
            inherit symbol coingecko_id;
            active = true; # Show in the top bar, not just the dropdown
            title = "";
            exchange = "Coingecko";
          };
      in
      {
        exchange = "Coingecko";
        # The whole coin list is one JSON string (schema type "s")
        coins = builtins.toJSON {
          coins = [
            (mkCoin {
              symbol = "ETH/USD";
              coingecko_id = "ethereum";
            })
          ];
        };
      };
  };

  programs.gnome-shell.extensions = [
    {
      # nixpkgs packages crypto-price-tracker v51, which sets
      # St.BoxLayout:vertical; GNOME Shell 51 removed that property, so
      # enable() throws and the extension stays in ERROR. Drop this patch once
      # upstream builds its box layouts with `orientation`.
      package = pkgs.gnomeExtensions.crypto-price-tracker.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace extension.js models/addCoinMenuItem.js models/addCoinSourceBoxLayout.js \
            --replace-fail "vertical: true," "orientation: Clutter.Orientation.VERTICAL,"
          substituteInPlace models/addCoinMenuItem.js \
            --replace-fail "import St from 'gi://St';" "import St from 'gi://St';
          import Clutter from 'gi://Clutter';"
        '';
      });
    }
  ];
}
