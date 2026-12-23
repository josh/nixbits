{
  lib,
  age,
  age-plugin-tpm,
  nur,
}:
let
  # nixpkgs 26.11 may stay on a release that can't decrypt files from age 1.4.
  age-plugin-tpm' =
    if lib.strings.versionAtLeast age-plugin-tpm.version "1.1.0" then
      age-plugin-tpm
    else
      nur.repos.josh.age-plugin-tpm;
in
# Build against the bundled age so the plugin's `meta.broken` checks the real pairing.
(age-plugin-tpm'.override { inherit age; }).overrideAttrs (previousAttrs: {
  passthru = (previousAttrs.passthru or { }) // {
    tests = { };
  };
})
