# Codex Monitor for macOS

<p align="center">
  <img src="Resources/AppIcon-1024.png" width="180" alt="Codex Monitor 图标">
</p>

<p align="center">
  一个注重隐私的 macOS 原生菜单栏 Codex 用量面板。
</p>

<p align="center">
  <strong>简体中文</strong> · <a href="README.en.md">English</a>
</p>

> [!IMPORTANT]
> Codex Monitor 是独立的非官方项目，与 OpenAI 不存在隶属或背书关系。Codex 本地文件格式不是稳定的公开 API，后续版本可能发生变化。

## 界面预览

<p align="center">
  <img src="docs/screenshots/dashboard-zh.png" width="680" alt="Codex Monitor 中文界面预览">
</p>

<p align="center"><sub>预览图使用合成演示数据，不包含真实账户或日志信息。</sub></p>

## 功能

- 显示每周剩余额度和重置时间
- 显示套餐类型和脱敏后的账户邮箱
- 统计今日及最近 30 天 Token 用量
- 展示最近七天用量图表和最常用模型
- 根据自定义 API 单价估算等价费用
- 显示额外额度状态，支持自动刷新和快速打开日志目录
- 使用原生 SwiftUI 构建，不包含网络客户端

费用数据不是 ChatGPT 或 Codex 的订阅账单，仅由本地 Token 用量乘以设置中的 API 单价计算得出。

## 工作原理

Codex Monitor 从 `~/.codex` 读取本地 Codex 数据：

- 从会话 JSONL 文件读取模型名称、Token 计数和额度窗口。
- 从 `auth.json` 读取用于展示的账户邮箱和套餐类型。
- 不收集或展示会话正文、提示词、回复内容、访问令牌和刷新令牌。

所有解析均在本机完成。应用不包含网络请求代码，也不会上传遥测数据。

## 环境要求

- macOS 14 或更高版本
- Xcode 16 或兼容的 Swift 6 工具链
- 本机已使用 Codex，并在 `~/.codex` 下存在会话数据

## 构建和运行

```bash
chmod +x scripts/build-app.sh
./scripts/build-app.sh
open "dist/Codex Monitor.app"
```

构建脚本会优先使用 `/Applications/Xcode.app`，并为本地运行执行临时签名。

## 构建 DMG

```bash
chmod +x scripts/build-dmg.sh
./scripts/build-dmg.sh
```

安装包生成于 `dist/Codex-Monitor-0.2.0.dmg`。打开后将 Codex Monitor 拖入 Applications 即可安装。

临时签名适用于本机使用；公开分发需要 Apple Developer ID 签名和公证。

## 隐私和安全

- 所有数据仅在本机处理。
- 邮箱在界面显示前会进行脱敏。
- 只解析生成用量统计所必需的字段。
- 禁止在 Issue、测试夹具或提交记录中包含真实 Codex 文件。
- `.gitignore` 已排除常见密钥、日志、数据库、证书、构建产物和磁盘镜像。

本仓库未包含任何凭证、私钥、账户标识、会话日志、邮箱地址或机器专属绝对路径。

## 已知限制

Codex 本地存储属于实现细节。未来 Codex 更新后，可能需要同步调整 `CodexLogReader.swift`。用量与费用均为本地估算，不是官方账单记录。

## 项目结构

```text
Sources/CodexMonitorApp/       SwiftUI 菜单栏界面
Sources/CodexMonitorCore/      本地日志解析和用量模型
Tests/CodexMonitorCoreTests/   解析器与费用计算测试
Resources/                     应用图标和 Info.plist
scripts/                       App 与 DMG 打包脚本
```

## 参与贡献

欢迎提交 Issue 和 Pull Request。提交前请运行 `swift test`，测试必须使用合成数据，并对诊断输出进行脱敏。

## 开源许可证

本项目采用 [MIT License](LICENSE)。你可以自由使用、修改、分发及用于商业项目，但需要保留原始版权和许可声明。
