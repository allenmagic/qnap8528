{
  description = "QNAP ITE8528 EC kernel module";

  # Only used for `nix build`/`nix flake check` inside this repository.
  # When consumed as a flake input, the module builds against the host's own nixpkgs
  # (the system's kernel, whatever branch it uses). Pin to the current stable
  # NixOS release so in-repo checks match what stable users actually run.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
    in
    {
      # Adds `qnap8528` to every `linuxPackagesFor` set, so
      # `config.boot.kernelPackages.qnap8528` always matches the running kernel.
      overlays.default = import ./nix/overlay.nix;

      nixosModules.default = {
        imports = [ ./nix/module.nix ];
      };

      packages = lib.genAttrs [ "x86_64-linux" ] (system: {
        default = self.packages.${system}.qnap8528;
        qnap8528 = nixpkgs.legacyPackages.${system}.linuxPackages.callPackage ./nix/qnap8528.nix { };
      });

      checks = lib.genAttrs [ "x86_64-linux" ] (system: {
        qnap8528 = self.packages.${system}.qnap8528;
      });
    };
}
