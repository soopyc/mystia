{
  lib,
  stdenv,
  fetchFromGitHub,
  nodejs_24,
  pnpm_10_latest, # kochan i hate you a lot
  python311,
  makeWrapper,
  fetchPnpmDeps,
  pnpmConfigHook,
}:
stdenv.mkDerivation (final: {
  pname = "bsky-pds";
  version = "0.6.0+bd7e82a7"; # 0.4.5051
  # upstream versioning is like this to accomodate their (arguably terrible) auto-update legacy code

  patchFlags = "-p2";
  # patches = [
  #   ./update-pnpm-to-11.diff
  # ];

  src = fetchFromGitHub {
    owner = "bluesky-social";
    repo = "pds";
    rev = "bd7e82a70ec9042a962256d83493fd294fc76726";
    hash = "sha256-C1nQuVZ8xPb5vWREMmRHhEo46SW0S2PnrkMY3ajd5x0=";
  };
  sourceRoot = "${final.src.name}/service";

  nativeBuildInputs = [
    nodejs_24
    pnpm_10_latest
    makeWrapper
    pnpmConfigHook
    python311 # node-gyp
    # pkg-config # node-gyp?
  ];

  pnpmDeps = fetchPnpmDeps {
    inherit (final)
      pname
      version
      src
      sourceRoot
      ;
    pnpm = pnpm_10_latest;
    fetcherVersion = 5;
    hash = "sha256-Pu2Ngj7fy+cMROcW6sr3btjN/cYow4tie2DkroFVlbY=";
  };

  buildPhase = ''
    # https://github.com/NixOS/nixpkgs/pull/296697/files#r1617595593
    # maybe instead of this hack we can just use nixpkgs' node-gyp instead?
    export npm_config_nodedir=${nodejs_24}
    # we need to run this because pnpmDeps doesn't run scripts.
    (
      cd node_modules/.pnpm/node_modules/better-sqlite3
      pnpm run build-release
      # regular `install` has prebuild-install which does an unnecessary request to github api
    )

    pnpm i --production --frozen-lockfile
  '';

  installPhase = ''
    mkdir -p $out/lib/bsky-pds
    cp -r . $out/lib/bsky-pds
    makeWrapper "${lib.getExe nodejs_24}" "$out/bin/bsky-pds" \
      --add-flags "$out/lib/bsky-pds/index.ts" \
      --set-default NODE_ENV production
  '';

  meta = {
    description = "Official TypeScript implementation of the Bluesky personal data server";
    homepage = "https://github.com/bluesky-social/pds";
    license = with lib.licenses; [
      asl20
      mit
    ];
    maintainers = with lib.maintainers; [ soopyc ];

    mainProgram = "bsky-pds";
  };
})
