{
  lib,
  buildNpmPackage,
  fetchzip,
  nodejs_22,
}:

buildNpmPackage (finalAttrs: {
  pname = "actual-cli";
  version = "26.11.0";

  nodejs = nodejs_22;

  src = fetchzip {
    url = "https://registry.npmjs.org/@actual-app/cli/-/cli-${finalAttrs.version}.tgz";
    hash = "sha256-KEkyo29STcCxvTHKy9ULHMfsLvsB9EP1wmzM8OQ8GgU=";
  };

  npmDepsHash = "sha256-HtPUs06wz3pNMsRf4Ejs2Yc9iFECRVXQR1yYaG2KgU0=";

  postPatch = ''
    cp ${./package-lock.json} package-lock.json
  '';

  dontNpmBuild = true;

  meta = {
    description = "Command-line interface for Actual Budget data on a sync server";
    homepage = "https://actualbudget.org/docs/api/cli";
    license = lib.licenses.mit;
    mainProgram = "actual";
    platforms = [ "x86_64-linux" ];
  };
})
