# Changelog

## 2026.1.0.1 (unreleased)

- Verify existing and newly downloaded Microsoft packages against the pinned SHA256 values. Stop packaging on failure and clean up incomplete downloads.
- Update the bundled Microsoft v14 x86 and x64 runtimes to `14.52.37025.0`. Keep the pinned 2005–2013 packages.
- Preserve the architecture and version selections. Log each installer exit code, report failures, and request a restart only when required.
- Identify VCRedistSetup as a third-party bundle. Preserve the original author's MIT license and copyright.
- Validate downloads, Microsoft signatures, and installer metadata in Windows CI. Attach the executable and its checksum to the build and create a draft only from a verified release tag.
- Check Microsoft v14 daily and publish verified updates with the executable and checksum as separate release assets.
