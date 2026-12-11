{
  stdenv,
  fetchFromGitHub,
  kernel,
  kernelModuleMakeFlags,
  lib,
}:

stdenv.mkDerivation {
  pname = "vendor-reset";
  version = "unstable-2026-06-29-${kernel.version}";

  src = fetchFromGitHub {
    owner = "gnif";
    repo = "vendor-reset";
    rev = "cbb4dd50926337e0f9fe1dd1e8a74aa5cb3448a7";
    hash = "sha256-oOiMXIARMSDWm/PChfPV/hJEHe1258Infu4NXC6okn8=";
  };

  nativeBuildInputs = kernel.moduleBuildDependencies;

  hardeningDisable = [ "pic" ];

  # https://github.com/NixOS/nixpkgs/commit/976984ad4730028f3537dfaf04e632e410b77889
  # https://github.com/NixOS/nixpkgs/pull/571181
  # https://github.com/NixOS/nixpkgs/issues/575192#issuecomment-6235759112
  makeFlags = kernelModuleMakeFlags ++ [
    "KVER=${kernel.modDirVersion}"
    "KDIR=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
    "INSTALL_MOD_PATH=${placeholder "out"}"
    "INSTALL_MOD_DIR=kernel/drivers/misc"
    "DEPMOD=true"
  ];

  installTargets = [ "modules_install" ];
  installFlags = [
    "-C"
    "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
    "M=$(PWD)"
  ];

  # installPhase = ''
  #   install -D vendor-reset.ko -t "$out/lib/modules/${kernel.modDirVersion}/kernel/drivers/misc/"
  # '';

  enableParallelBuilding = true;

  meta = {
    description = "Linux kernel vendor specific hardware reset module";
    homepage = "https://github.com/gnif/vendor-reset";
    license = lib.licenses.gpl2Only;
    maintainers = [ ];
    platforms = [ "x86_64-linux" ];
    broken = kernel.kernelOlder "4.19";
  };
}
