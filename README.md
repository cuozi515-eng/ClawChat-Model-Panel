# ClawPanel 6.1 Beta

Windows x64 非官方模型管理器。集中管理 Codex、Claude Code、DeepSeek Harness 和 Antigravity CLI，支持自定义 API 服务商。

## 下载

| 版本 | 使用方法 |
| --- | --- |
| [桌面版（推荐）](https://github.com/cuozi515-eng/ClawChat-Model-Panel/releases/download/v6.1.0-beta.1/ClawPanel-Desktop-6.1-beta.zip) | 解压后双击 ClawPanel.exe |
| [终端版](https://github.com/cuozi515-eng/ClawChat-Model-Panel/releases/download/v6.1.0-beta.1/ClawPanel-CLI-6.1-beta.zip) | 解压后在该目录打开 PowerShell，输入 .\\claw.exe |
| [发布说明和源码](https://github.com/cuozi515-eng/ClawChat-Model-Panel/releases/tag/v6.1.0-beta.1) | [回退到 5.0](https://github.com/cuozi515-eng/ClawChat-Model-Panel/releases/tag/v5.0.0-beta.1) |

两个版本共用本机配置。未签名的便携测试版，依赖 Windows PowerShell 5.1 和 .NET Framework 4.8。请先安装并登录相应客户端。

## Antigravity 模型切换

![模拟环境下的 Antigravity 界面](agy61.png)

首次登录后刷新模型，选择模型再点击「保存 CLI 默认模型」。新开的 CLI 会话读取该偏好，可用 /model 核对。换模型时强度重置为默认。持久保存指定强度需要列表中有对应完整标签，也可直接选择「单次启动」。不强制改变已有 ClawChat 会话、IDE 或桌面应用。

## 自定义 API

![服务商管理窗口](api-view.png)

从右上角打开「API 服务商」，填写服务商名称、协议、接口根地址与密钥。可拉取模型、手动填写模型 ID、测试文本对话并保存。支持 OpenAI Chat、Responses、Anthropic Messages 和 Google 原生接口，Google 原生仅用于拉取和测试。

测试会向所填地址发送凭据，测试对话可能扣费。密钥优先使用 Windows 账户加密，无法使用时提示设置保险库密码。请勿上传备份和凭据。

**同步范围**仅限 ClawChat 的 DeepSeek Harness 专用配置。先从托盘退出 ClawChat，再点「同步并启动 ClawChat」。每次使用需从面板启动，密钥会传给该进程及其子进程。仅使用可信线路。可撤销同步，遇到外部改动时会停止覆盖。

Codex 和 Claude Code 修改用户默认值，会影响其他共用配置的应用。DeepSeek 桌面端与 ClawChat 专用配置分别保存。普通配置保存后可用同目录 .bak 文件恢复。

## 终端示例

~~~powershell
.\\claw.exe --help
.\\claw.exe list codex
.\\claw.exe preview codex 1 high
.\\claw.exe list agy --refresh
.\\claw.exe set-default agy "完整模型名称" default
.\\claw.exe providers
.\\claw.exe api --help
~~~

## 构建与测试

在 Windows x64 源码目录中运行 ./build.ps1 生成两个程序。./test.ps1 检查缓存、回读、备份与冲突保护。Fake.cs、qa.ps1、Verify.cs、mock.py 为开发测试文件，普通用户无需运行。

已在隔离配置和本地模拟服务上测试，未使用真实账号验证模型调用、计费、工具调用及 ClawChat 端到端同步。请先备份配置。
