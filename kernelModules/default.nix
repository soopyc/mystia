let
  mkExtension = name: drv: (final: prev: { ${name} = final.callPackage (import drv) { }; });
in
{
  vendor-reset = mkExtension "vendor-reset" ./vendor-reset.nix;
}
