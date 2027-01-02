# VCRedistSetup

🌍 **[简体中文](README-CN.md) | [English](README.md)**

VCRedistSetup is a third-party, offline installer for Microsoft Visual C++ Redistributables. Microsoft supplies the runtime packages. VCRedistSetup is maintained by [dmcdark](https://github.com/dmcdark), based on the original work of YukiIsait ([upstream repository](https://github.com/NixaVulpi/VCRedistSetup)).

## Preview

![Preview of the original installer](Preview/Preview.png)

## Download

- [GitHub Releases](https://github.com/dmcdark/VCRedistSetup/releases)
- Check the installer SHA256 against the release's `SHA256SUMS.txt`.
- Supported targets for this bundle are x86 and x64 Windows 10 or later. Administrator access is required. Windows on Arm is outside the tested targets.

## Packages and installation

- Includes Visual C++ 2005, 2008, 2010, 2012, 2013, and v14, each in x86 and x64. See `V14Version` in [VCRedistSetup.iss](VCRedistSetup.iss) for the currently bundled v14 version.
- Choose x86 for 32-bit applications. On x64 Windows you may also need x64 for 64-bit applications. Older applications may require a specific older runtime.
- If installation stops, note the component and exit code. The setup log is in the Windows temporary directory. Restart if Setup reports that Windows requires it.
- For unattended use, supply `/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /RESTARTEXITCODE=3010`. Exit code 3010 means installation succeeded and a restart is required. A failure may leave earlier components installed.

## Build and release

GitHub Actions checks Microsoft's v14 x86 and x64 downloads every day at midnight UTC+8. It skips the build when the versions are unchanged. After a matching newer pair passes Microsoft signature and SHA256 checks and the Windows build succeeds, the workflow updates `main` and publishes a release with `VCRedistSetup.exe` and `SHA256SUMS.txt` as separate downloads. The older runtimes use pinned packages. Use `check_for_updates` to run the same check on demand.

Run `./Download.ps1` with PowerShell 7 or Windows PowerShell 5.1, then compile `VCRedistSetup.iss` with Inno Setup 6.3 or newer in the 6.x series on Windows. The [Package workflow](.github/workflows/package.yaml) runs both PowerShell test suites and adds the verified executable and SHA256 file as an artifact.

Push maintenance changes to `main` to trigger the Package workflow. Before tagging a release, manually run the workflow on `main` with `install_smoke_tests` enabled. It exercises the x86 and x64 presets in separate disposable Windows runners. Tag the verified commit as `v` followed by `AppVersion`. The tag build runs the same install checks before creating a release draft. Review the checksum, release notes, and installation results before publishing it. See the [changelog](CHANGELOG.md) and [technical audit](docs/TECHNICAL_AUDIT.md).

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE.md) file for details.

## Official links

- [Microsoft Visual C++ Redistributable latest supported downloads](https://learn.microsoft.com/en-US/cpp/windows/latest-supported-vc-redist)
- [Visual C++ What's New 2003 through 2015](https://learn.microsoft.com/zh-cn/cpp/porting/visual-cpp-what-s-new-2003-through-2015)
