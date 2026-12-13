{
  description = "OpenCode Rune desktop client for Linux";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
  };

  outputs =
    { self, nixpkgs }:
    let
      forAllSystems = nixpkgs.lib.genAttrs [
        "aarch64-linux"
        "x86_64-linux"
      ];
    in
    {
      overlays.default = final: _: {
        opencode-rune = final.callPackage ./package.nix { };
      };

      packages = forAllSystems (system: {
        opencode-rune = nixpkgs.legacyPackages.${system}.callPackage ./package.nix { };
        default = self.packages.${system}.opencode-rune;
      });

      apps = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          update = pkgs.writeShellApplication {
            name = "update";
            runtimeInputs = with pkgs; [
              curl
              jq
              nix
            ];
            text = ''
              exec ${pkgs.runtimeShell} ${./update.sh} "$PWD"
            '';
          };
        in
        {
          update = {
            type = "app";
            program = nixpkgs.lib.getExe update;
            meta.description = "Update the pinned OpenCode Rune release";
          };
        }
      );

      checks = forAllSystems (system: {
        inherit (self.packages.${system}) opencode-rune;
      });
    };
}
