# Changelog

## 2026.1.0.0 (unreleased)

- Verify existing and newly downloaded Microsoft packages against the pinned SHA256 values. Stop packaging on failure and clean up incomplete downloads.
- Keep all 12 package entries. The bundled v14 runtime is `14.50.35719.0`.
- Preserve the architecture and version selections. Log each installer exit code, report failures, and request a restart only when required.
- Identify VCRedistSetup as a third-party bundle. Preserve the original author's MIT license and copyright.
- Validate downloads, Microsoft signatures, and installer metadata in Windows CI. Attach the executable and its checksum to the build and create a draft only from a verified release tag.
