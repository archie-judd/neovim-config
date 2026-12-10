{
  inputs = {
    flake-utils.url = "github:numtide/flake-utils";
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    telescope-words.url = "github:archie-judd/telescope-words.nvim?ref=development";
    blink-cmp-words.url = "github:archie-judd/blink-cmp-words?ref=development";
  };

  outputs =
    {
      flake-utils,
      nixpkgs,
      nixpkgs-unstable,
      telescope-words,
      blink-cmp-words,
      ...
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        allowUnfreePredicate =
          pkg:
          builtins.elem (nixpkgs.lib.getName pkg) [
            "neotest-vitest"
            "eyeliner.nvim"
            "copilot-language-server"
          ];
        overlays = import ./overlays.nix { };
        pkgs = import nixpkgs {
          system = system;
          overlays = overlays;
          config = {
            allowUnfreePredicate = allowUnfreePredicate;
          };
        };
        pkgs-unstable = import nixpkgs-unstable {
          system = system;
          overlays = overlays;
          config = {
            allowUnfreePredicate = allowUnfreePredicate;
          };
        };

        neovim = pkgs.callPackage ./neovim.nix {
          pkgs = pkgs;
          pkgs-unstable = pkgs-unstable;
          telescope-words = telescope-words;
          blink-cmp-words = blink-cmp-words;
        };

        neovim-minimal = pkgs.callPackage ./neovim-minimal.nix {
          pkgs = pkgs;
          pkgs-unstable = pkgs-unstable;
        };

        nvim = pkgs.writeShellApplication {
          name = "nvim";
          text = ''${neovim.package}/bin/nvim "$@"'';
          runtimeInputs = neovim.extraPackages;
        };

        nvim-minimal = pkgs.writeShellApplication {
          name = "nvim";
          text = ''${neovim-minimal.package}/bin/nvim "$@"'';
          runtimeInputs = neovim-minimal.extraPackages;
        };

        # A script to run neovim with a custom configuration use like nvim-rtp <path-to-nvim-config>
        nvim-rtp = pkgs.writeShellApplication {
          name = "nvim-rtp";
          text = builtins.readFile ./scripts/nvim-rtp.sh;
          runtimeInputs = [ nvim ];
        };

      in
      {
        packages = {
          default = nvim;
          nvim-minimal = nvim-minimal;
          nvim-rtp = nvim-rtp;
        };
      }
    );
}
