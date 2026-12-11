{
  description = "Just a bunch of packages";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.zst";

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    flake-compat = {
      url = "github:edolstra/flake-compat";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      treefmt-nix,
      ...
    }@inputs:
    let
      inherit (nixpkgs) lib;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        # "x86_64-darwin" # sad to see this go tbh.
        "aarch64-darwin"
      ];
      forAllSystems =
        fn:
        nixpkgs.lib.genAttrs systems (
          system:
          fn {
            inherit system;
            pkgs = nixpkgs.legacyPackages.${system};
          }
        );

      treefmtEval = forAllSystems ({ pkgs, ... }: treefmt-nix.lib.evalModule pkgs ./treefmt.nix);
    in
    {
      packages = forAllSystems ({ pkgs, ... }: import ./packages/all-packages.nix inputs { } pkgs);
      overlays.default = import ./packages/all-packages.nix inputs;

      formatter = forAllSystems ({ system, ... }: treefmtEval.${system}.config.build.wrapper);
      checks = forAllSystems (
        { system, ... }:
        {
          formatting = treefmtEval.${system}.config.build.check self;
        }
      );

      devShells = forAllSystems (
        { pkgs, ... }:
        {
          default = pkgs.mkShellNoCC {
            packages = [
              pkgs.nix-fast-build
              pkgs.ratchet
            ];
          };
        }
      );

      kernelModules = lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (_: import ./kernelModules);

      nixosModules = {
        fixups = lib.modules.importApply ./modules/fixups { };
        vmauth = lib.modules.importApply ./modules/vmauth { };
        arrpc = lib.modules.importApply ./modules/arrpc { };
        bsky-pds = lib.modules.importApply ./modules/bsky-pds { };
        mautrix-discord = lib.modules.importApply ./modules/mautrix-discord.nix { };
        anubis = lib.modules.importApply ./modules/anubis { inherit self; };
        stalwart-minimal = lib.modules.importApply ./modules/stalwart-minimal.nix;
      };

      nixosTests = forAllSystems (
        { pkgs, ... }:
        {
          anubis = pkgs.callPackage ./tests/anubis.nix { } {
            module = self.nixosModules.anubis;
          };
        }
      );
    };
}
