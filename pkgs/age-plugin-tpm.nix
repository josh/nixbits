{
  age-plugin-tpm,
  nur,
}:
(
  if age-plugin-tpm.meta.available then
    age-plugin-tpm
  else
    age-plugin-tpm.override { age = nur.repos.josh.age_1_3; }
).overrideAttrs
  (previousAttrs: {
    passthru = (previousAttrs.passthru or { }) // {
      tests = { };
    };
  })
