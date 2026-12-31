# VCRedistSetup 技术审计

审计日期：2026-12-31。基线提交：`7fab2b46ab5509ae6d5fabd99ffb4467370fe176`（2025-11-30）。

## 仓库基线

- GitHub API 确认 `dmcdark/VCRedistSetup` 是 `NixaVulpi/VCRedistSetup` 的公开 Fork。两个 `main` 指向同一提交，提交差异为零。Fork 没有远端标签，最新 Release 接口返回 404。
- 上游标签为 `v14.42.34433.0`、`v14.44.35208.0` 和 `v14.50.35719.0`。[上游最新 Release](https://github.com/NixaVulpi/VCRedistSetup/releases/tag/v14.50.35719.0) 与 `main` 对应。
- 工作区原为空，克隆后没有暂存、未暂存或未跟踪变更。远端没有 `maintenance/2026-refresh`。本地在该分支从 Fork 的 `main` 开始维护。
- 仓库元数据标示当前用户有管理和推送权限。GitHub 集成创建分支返回 403，GitHub CLI 则已确认使用维护者账户。

## 基线发现

- **High · Download.ps1**：已有文件直接跳过。下载和哈希失败可能继续执行，且直接写入最终路径。验证缓存、使用临时文件、验证后移动，并让失败以非零状态终止。
- **High · VCRedistSetup.iss**：`[Run]` 没有将子安装器退出码转成安装结果，`AlwaysRestart=yes` 要求每次重启。按原顺序运行所选组件，记录组件与退出码，并区分失败和需要重启。
- **High · .github/workflows/package.yaml**：标签匹配宽泛，整个工作流持有写权限，调用两个第三方 Action，且常规变更没有构建验证。将验证与发行动作分开，只在正式标签与安装器版本一致且验证通过后创建草稿。
- **Medium · VCRedistSetup.iss**：安装器将发布者和版权标注为 Microsoft，显示的安装器版本也落后于仓库标签。保留原始作者署名并独立管理整合包版本。
- **Medium · VCRedist.csv**：当前 12 条记录均通过下载和 SHA256 对照。保留这些固定的 URL 和哈希。2005、2008 两代的安装和重启参数仍需在 Windows 上验证。
- **Medium · README.md / README-CN.md**：下载链接指向旧地址和第三方网盘。更新为 Fork 的 Releases，说明系统要求、组件和安装日志。
- **Low · LICENSE.md**：MIT 版权归 YukiIsait，原样保留。
- **Low · .gitignore**：已排除下载目录和编译产物。
- **Low · Icon.ico / Preview/**：图标可识别为 Windows ICO，预览是有效 PNG，但展示旧安装界面及名称。保留原素材，在 README 中注明为历史截图。

## 安装包核对

逐条从 CSV 原始 URL 通过 HTTPS 获取完整文件。下列 12 条都直接在表列域名返回 HTTP 200，大小非零，SHA256 与 CSV 一致，PE 中存在签名数据。签名数据的存在与 Windows 对其真实性的验证是两项独立检查。

- `80 2005 x64` · download.microsoft.com · 3,179,000 字节 · SHA256 匹配 · MSI 标示 AMD64。
- `80 2005 x86` · download.microsoft.com · 2,710,520 字节 · SHA256 匹配 · MSI 标示 Intel。
- `90 2008 x64` · download.microsoft.com · 5,211,080 字节 · SHA256 匹配 · 内含 MSI，架构待复核。
- `90 2008 x86` · download.microsoft.com · 4,483,040 字节 · SHA256 匹配 · 内含 MSI，架构待复核。
- `100 2010 x64` · download.microsoft.com · 10,277,328 字节 · SHA256 匹配 · MSI 标示 x64。
- `100 2010 x86` · download.microsoft.com · 8,993,744 字节 · SHA256 匹配 · MSI 标示 Intel。
- `110 2012 x64` · download.microsoft.com · 7,186,992 字节 · SHA256 匹配 · 包内清单标示 x64。
- `110 2012 x86` · download.microsoft.com · 6,554,576 字节 · SHA256 匹配 · 包内清单标示 x86。
- `120 2013 x64` · download.visualstudio.microsoft.com · 7,200,744 字节 · SHA256 匹配 · 包内清单标示 x64。
- `120 2013 x86` · download.visualstudio.microsoft.com · 6,510,136 字节 · SHA256 匹配 · 包内清单标示 x86。
- `140 2015–2022 x64` · download.visualstudio.microsoft.com · 18,558,944 字节 · SHA256 匹配 · 包内清单标示 x64。
- `140 2015–2022 x86` · download.visualstudio.microsoft.com · 6,876,208 字节 · SHA256 匹配 · 包内清单标示 x86。

两种目标架构的 12 个外层 EXE 均为 32 位启动程序，因此不能用外层 PE 架构推断运行库架构。[Microsoft 官方下载与架构说明](https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist)

## 验证计划

1. 用本地假下载内容覆盖缓存、重下、网络失败、空文件、错误哈希和 CSV 错误，确认失败阻止打包。
2. 在 Windows 上逐项检查 Authenticode 签名，编译并验证 EXE 的版本和发布者。
3. 在可还原的 Windows 环境中验证 x64 和 x86 组件筛选、旧版 MSI、已安装新版 v14、失败日志及重启行为。成功后才批准正式发布。
