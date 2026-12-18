# Configure the nvf editor, language tools, navigation, and UI plugins.
{ lib, ... }:
{
  programs.nvf = {
    enable = true;
    defaultEditor = true; # $EDITOR

    settings = {

      vim = {
        viAlias = true;
        vimAlias = true;
        opts.expandtab = true;

        spellcheck = {
          enable = true;
          programmingWordlist.enable = true; # camelCase-aware word list
        };

        #  LSP
        lsp = {
          enable = true; # language modules hook into this
          formatOnSave = true;
          trouble.enable = true; # diagnostics list
          presets.harper.enable = true; # prose checker
          # lspsaga and lspkind are disabled.
        };

        # Format once, synchronously, before writing so the file on disk matches
        # the saved buffer; nvf's default also reformats asynchronously after save.
        formatter.conform-nvim.setupOpts.format_after_save = null;

        #  Languages  Treesitter, formatting and extra linting are on for every language enabled below.
        languages = {
          enableFormat = true;
          enableTreesitter = true;
          enableExtraDiagnostics = true;

          bash.enable = true;
          docker.enable = true;
          env.enable = true;
          json.enable = true;
          lua.enable = true;
          nix = {
            enable = true;
            format.type = [ "nixfmt" ]; # Match repository formatting on save
          };
          python.enable = true;
          sql.enable = true;
          toml.enable = true;
        };

        #  Visuals
        visuals = {
          # blink-indent.enable = true; # indent guides
          # cinnamon-nvim stays off; smooth scrolling is mini.animate below.
          fidget-nvim.enable = true; # LSP progress
          highlight-undo.enable = true; # flash undone text
          indent-blankline.enable = true; # indent guides
          nvim-scrollbar.enable = true;
          # nvim-web-devicons.enable = true;
        };

        statusline.lualine = {
          enable = true;
          integrations.breadcrumbs = {
            nvim-navic.enable = true; # breadcrumbs, in the statusline
            navbuddy.enable = true; # symbol tree navigator
          };
        };

        theme = {
          enable = true;
          name = "tokyonight";
          style = "night";
        };

        #  Editing
        autopairs.nvim-autopairs.enable = true;
        autocomplete.blink-cmp.enable = true; # nvim-cmp stays off
        snippets.luasnip.enable = true;
        comments.comment-nvim.enable = true;
        # treesitter.context stays off: the sticky scope header steals a top line.

        #  Navigation and UI
        filetree.neo-tree.enable = true;
        tabline.nvimBufferline.enable = true;
        telescope.enable = true;
        projects.project-nvim.enable = true;
        dashboard.alpha.enable = true;
        notify.nvim-notify.enable = true;
        notes.todo-comments.enable = true;

        binds.whichKey.enable = true; # press <leader> and wait for the key list

        terminal.toggleterm = {
          enable = true;
          lazygit.enable = true;
        };

        ui = {
          borders.enable = true;
          colorizer.enable = true; # renders colour codes
          fastaction.enable = true; # quick code action picker
          noice.enable = true; # command line and message UI
          smartcolumn = {
            enable = true;
            setupOpts.custom_colorcolumn = {
              nix = "110";
              ruby = "120";
              java = "130";
              go = [
                "90"
                "130"
              ];
            };
          };
        };

        #  Git
        git = {
          enable = true;
          gitsigns.enable = true;
          # gitsigns.codeActions stays off: it emits a debug message on every attach.
          neogit.enable = true;
        };

        #  Utilities
        utility = {
          diffview-nvim.enable = true;
          grug-far-nvim.enable = true; # project-wide search and replace
          smart-splits.enable = true; # window and pane movement
          surround.enable = true;
          undotree.enable = true;
          motion = {
            leap.enable = true;
            # precognition stays off: its virtual-line motion hints redraw on
            # every cursor move, which stutters mini.animate's scrolling.
          };
        };

        # Mini modules
        mini = {
          # Sensible option defaults and the `\` prefix for toggling options.
          basics.enable = true;
          # Richer `a`/`i` text objects: arguments, brackets, quotes, tags.
          ai.enable = true;
          # Animate scroll and resize while leaving cursor and popup motion immediate.
          animate = {
            enable = true;
            setupOpts = {
              # Cursor animation stutters in herdr; open/close fight noice.
              cursor.enable = false;
              open.enable = false;
              close.enable = false;
              scroll = {
                enable = true;
                timing = lib.generators.mkLuaInline ''
                  require("mini.animate").gen_timing.linear({ duration = 120, unit = "total" })
                '';
              };
              resize = {
                enable = true;
                timing = lib.generators.mkLuaInline ''
                  require("mini.animate").gen_timing.linear({ duration = 100, unit = "total" })
                '';
              };
            };
          };
        };
      };
    };
  };

  # nvf's module sets only EDITOR.
  home.sessionVariables.VISUAL = "nvim";
}
