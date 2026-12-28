# ClawPanel 5.0 Beta

Windows x64 中文模型管理器。为同时使用 ClawChat 和多个 AI 客户端的人设计，独立运行，非官方项目。

## 下载一个版本即可

| 版本 | 下载 | 启动 |
| --- | --- | --- |
| 桌面版 · 推荐 | [ClawPanel-Desktop-5.0-beta.1.zip](https://github.com/cuozi515-eng/ClawChat-Model-Panel/releases/download/v5.0.0-beta.1/ClawPanel-Desktop-5.0-beta.1.zip) | 解压后双击 ClawPanel.exe |
| 终端版 | [ClawPanel-CLI-5.0-beta.1.zip](https://github.com/cuozi515-eng/ClawChat-Model-Panel/releases/download/v5.0.0-beta.1/ClawPanel-CLI-5.0-beta.1.zip) | 解压后在该目录打开 PowerShell，运行 .\claw.exe |

两个版本共用本地配置和缓存。均为未签名的便携测试版，依赖 Windows PowerShell 5.1、.NET Framework 4.8 与 Windows 桌面环境，无需管理员权限。请先安装并登录对应客户端。没有附带账号、密钥或额度。

## 桌面版

![桌面版界面](view.png)

先在顶部切换客户端，再选模型、点击推理档位。已配置一栏是保存前的状态，确认影响范围后再保存。Ctrl+1 到 Ctrl+4 切换客户端，F5 刷新，Ctrl+S 触发当前主操作（在 Antigravity 页面会启动独立终端）。

## 终端版

直接运行进入中文交互菜单，输入序号选择。也可以执行以下命令。

~~~powershell
.\claw.exe --help
.\claw.exe list codex
.\claw.exe preview codex 1 high
.\claw.exe apply codex 1 high
.\claw.exe list agy --refresh
~~~

客户端名称为 codex、claude、deepseek、agy。列表序号可能变化，自动化建议用完整名称，含空格时加双引号。preview 不写客户端配置。apply 会请求确认，追加 --yes 跳过确认。强度可以输入列表显示的中文或对应英文代号。default 在 Codex 选择模型默认强度，在 Claude 保持原值，在 DeepSeek 和 Antigravity 使用默认档位。错误返回非零退出码。

## 影响范围

| 客户端 | 功能和限制 |
| --- | --- |
| Codex | 从本机模型缓存读取模型与档位，修改用户默认值，影响共用配置的程序 |
| Claude Code | 读取用户设置中的模型环境变量，部分接口会忽略强度 |
| DeepSeek Harness | 区分 ClawChat 专用配置与桌面端默认线路。仅兼容部分 YAML 格式，首次指定桌面端强度会补充兼容设置和档位映射。修改 ClawChat 专用配置前先退出 ClawChat 并刷新 |
| Antigravity | 调用 agy models 获取候选项，指定模型和强度启动独立 CLI 会话，不切换 ClawChat 中的会话 |

Antigravity 首次成功查询后使用本机缓存，更换账号后请手动刷新。刷新失败保留旧列表，列表不代表当前权限。关闭后可删除 %LOCALAPPDATA%\ClawChatModelPanel\antigravity.json 清空缓存。

## 保存与恢复

写入前检查文件变动，写入后回读并核验同目录 .bak 备份。恢复时先退出相关客户端，用对应备份替换原文件。备份可能包含密钥，请勿上传。保存成功仅指本地写入，请重启客户端并在新会话中核对实际模型。不要同时使用多个工具写同一配置。

## 构建与测试

在 Windows x64 源码目录打开 PowerShell，运行 ./build.ps1 生成两个程序。./test.ps1 使用模拟列表和临时文件测试缓存、备份与并发修改保护。App.cs 将 Panel.ps1 嵌入两个程序。测试无需模型 API。
