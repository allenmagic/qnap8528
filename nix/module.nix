{
  config,
  lib,
  ...
}:

let
  cfg = config.hardware.qnap8528;
in
{
  options.hardware.qnap8528 = {
    enable = lib.mkEnableOption "the QNAP ITE8528 EC driver (exposes VPD, power recovery/EuP, fans, temperatures, buttons and LEDs of QNAP NAS devices)";

    skipHwCheck = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Skip the IT8528 hardware check at probe time. Needed on models with an
        ENE EC that does not report the correct chip ID (e.g. TS-464, TS-253D).
      '';
    };

    blinkSwOnly = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Disable hardware LED blinking and use software blinking only
        (slower and ties up the EC, but avoids hardware blink edge cases).
      '';
    };

    preserveLeds = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Keep LED states when the module is unloaded (e.g. during shutdown).
        Matches the upstream default.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    nixpkgs.overlays = [ (import ./overlay.nix) ];

    boot.extraModulePackages = [ config.boot.kernelPackages.qnap8528 ];
    boot.kernelModules = [ "qnap8528" ];

    boot.extraModprobeConfig =
      let
        params = lib.concatStringsSep " " (
          [ ]
          ++ lib.optional cfg.skipHwCheck "skip_hw_check=true"
          ++ lib.optional cfg.blinkSwOnly "blink_sw_only=true"
          ++ lib.optional (!cfg.preserveLeds) "preserve_leds=false"
        );
      in
      lib.optionalString (params != "") "options qnap8528 ${params}";
  };
}
