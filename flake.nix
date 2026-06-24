{
  description = "line profiler dev env";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-25.11";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        name = "TODO";

        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };
        inherit (pkgs) lib;
        inherit (builtins) map;

        python = pkgs.python310;

        uv = pkgs.writeScriptBin "uv" ''
          #!${pkgs.zsh}/bin/zsh
          set -eu -o pipefail
          UV_PYTHON=${python}/bin/python ${pkgs.uv}/bin/uv --no-python-downloads $@
        '';

        devPkgs = (
          [
            uv
            python
          ]
          ++ (with pkgs; [
            ruff
            basedpyright
            ty
            nil # nix language server
            nixfmt-rfc-style # nixpkgs-fmt is deprecated
          ])
        );

        devLibs = with pkgs; [
          stdenv.cc.cc
          # zlib
          # libglvnd
          # xorg.libX11
          # glib
          # eigen
        ];

        devLdLibs = pkgs.buildEnv {
          name = "${name}-dev-ld-libs";
          paths = map (lib.getOutput "lib") devLibs;
        };

        devEnv = pkgs.buildEnv {
          name = "${name}-dev-env";
          paths = devPkgs ++ devLibs;
        };

      in
      {
        devShells.default = pkgs.mkShellNoCC {
          packages = [ devEnv ];
          LD_LIBRARY_PATH = "${pkgs.lib.makeLibraryPath [ devLdLibs ]}";
          shellHook = ''
            if [[ -v h ]]; then
              export PATH=$h/bin:$PATH;
            else
              echo 'Project root env var h is not set.' >&2
            fi
          '';
        };
      }
    );
}
