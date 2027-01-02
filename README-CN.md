# VCRedistSetup

🌍 **[English](README.md) | [简体中文](README-CN.md)**

VCRedistSetup 是第三方 Microsoft Visual C++ 可再发行程序包离线整合安装工具。运行库由 Microsoft 提供。本项目由 [dmcdark](https://github.com/dmcdark) 维护，基于 YukiIsait 的原作（[上游仓库](https://github.com/NixaVulpi/VCRedistSetup)）。

## 预览图片

![原版安装界面预览](Preview/Preview.png)

## 下载链接

- [GitHub Releases](https://github.com/dmcdark/VCRedistSetup/releases)
- 使用发行版附带的 `SHA256SUMS.txt` 核对安装文件的 SHA256。
- 本整合包面向 Windows 10 或更高版本的 x86 和 x64 系统，安装需要管理员权限。Windows on Arm 暂不在测试范围内。

## 套件与安装

- 包含 Visual C++ 2005、2008、2010、2012、2013 和 v14 的 x86 与 x64 套件。当前内置 v14 版本见 [VCRedistSetup.iss](VCRedistSetup.iss) 中的 `V14Version`。
- 32 位应用需要 x86 运行库。在 x64 Windows 上，64 位应用可能还需要 x64 运行库。旧应用可能依赖指定版本的旧运行库。
- 安装中断时，请记录组件名称和错误码。安装日志位于 Windows 临时目录。若安装程序提示 Windows 需要重启，请安排重启。
- 无人值守安装可使用 `/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /RESTARTEXITCODE=3010`。退出码 3010 表示安装成功且需要重启。发生失败时，此前已完成的组件可能仍然留在系统上。

## 构建与发版

GitHub Actions 每天北京时间 00:00 检查微软的 v14 x86 和 x64 下载。没有新版时跳过构建。两种架构的新版本一致且通过微软签名、SHA256 和 Windows 编译检查后，工作流会更新 `main` 并发布 Release，分别附上 `VCRedistSetup.exe` 和 `SHA256SUMS.txt`。较早的运行库使用固定版本。也可通过 `check_for_updates` 手动检查。

用 PowerShell 7 或 Windows PowerShell 5.1 运行 `./Download.ps1`，再在 Windows 上用 Inno Setup 6.3 或更高的 6.x 版本编译 `VCRedistSetup.iss`。[Package 工作流](.github/workflows/package.yaml) 在两个 PowerShell 版本下运行测试，并上传经过验证的 EXE 和 SHA256 文件。

将维护改动推送到 `main` 即可触发 Package 工作流。发版打标签前，在 `main` 上手动运行工作流并启用 `install_smoke_tests`，分别在两个一次性 Windows 运行器中测试 x86 和 x64 安装选项。为通过验证的提交建立标签，标签格式为 `v` 加 `AppVersion`。标签构建会重复安装检查，通过后才会创建发行草稿。核对 SHA256、发行说明和安装测试结果后再发布。详见[变更记录](CHANGELOG.md)与[技术审计](docs/TECHNICAL_AUDIT.md)。

## 开源许可

此项目根据 MIT 许可证授权，详见 [LICENSE](LICENSE.md) 文件。

## 官方链接

- [Microsoft Visual C++ 可再发行程序包最新支持的下载](https://learn.microsoft.com/en-US/cpp/windows/latest-supported-vc-redist)
- [Visual C++ 新增功能 (2003 - 2015)](https://learn.microsoft.com/zh-cn/cpp/porting/visual-cpp-what-s-new-2003-through-2015)
