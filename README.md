# ClawPanel

Windows 上的中文模型管理器，面向同时使用 ClawChat 和多个本地 AI 客户端的用户。独立运行，非官方项目。

## 快速开始

从 [Releases](../../releases) 下载 Windows x64 压缩包，解压后双击 ClawPanel.exe。程序未签名，依赖 Windows PowerShell 5.1 和 .NET Framework 4.8。无需管理员权限。程序不附带模型、账户或 API 密钥。

| 入口 | 配置范围 |
| --- | --- |
| Codex | 从本机缓存读取模型及推理档位，保存到用户级配置，影响共用该配置的应用 |
| Claude Code | 从用户设置的环境变量读取模型，实际支持的强度取决于供应商 |
| DeepSeek Harness | 分开管理 ClawChat 专用配置与桌面端当前默认线路，仅兼容部分 YAML 结构 |
| Antigravity | 查询 agy models，指定模型和推理强度启动独立 CLI 会话，不改变 ClawChat 会话 |

## Antigravity 缓存

第一次进入时查询。成功后切换页面和重新启动都使用本机列表。模型与强度在离开页面、关闭窗口或启动会话时记住。切换账号或模型更新后点「刷新模型」。刷新失败保留旧列表，列表不代表当前权限。退出后可删除 %LOCALAPPDATA%\ClawChatModelPanel\antigravity.json 清空缓存。

## 写入与恢复

保存前检查文件变动，写入后回读并验证同目录 .bak 备份。关闭相关客户端后可用对应备份替换原文件恢复。备份可能含密钥，请勿上传配置或备份。保存成功仅指本地写入，新会话可能有独立参数。DeepSeek 自定义线路首次指定档位会补充兼容设置，第三方服务可能忽略或拒绝该参数。此版本只建议在有备份的情况下试用。

## 构建和测试

Windows x64，在源码目录运行 PowerShell 命令 ./build.ps1 编译，./test.ps1 使用模拟列表和临时缓存测试切页、持久化、重新加载及手动刷新。测试不调用模型 API。App.cs 将 Panel.ps1 嵌入单文件桌面程序，使用系统自带的 PowerShell 引擎。

反馈时请说明 Windows 版本、客户端版本及复现步骤，请勿附带 API 密钥、聊天内容或本机配置。
