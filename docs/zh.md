# Skydive Bridge 简体中文指南

[English](../README.md) · [日本語](ja.md) · [한국어](ko.md) · [Español](es.md)

这是一个非官方的实验性技能。Codex 可以将 Mac 桌面任务交给 Skydive，并以 JSON 格式接收报告。无需额外的图形界面。Skydive 会操作当前可见的桌面。

![Codex CLI 与测试回放（43 秒）](../.github/media/starhop-codex.gif)

[Codex CLI 与测试回放（43 秒）](https://github.com/ta-061/skydive-bridge/releases/download/v0.2.0/starhop-codex.mp4) · [原始操作录屏（32 秒）](https://github.com/ta-061/skydive-bridge/releases/download/v0.2.0/starhop.mp4)

在右侧的 Codex CLI 中输入请求后，左侧会回放之前 Skydive 收集三颗星的录像。Codex 再次从本地 Worker 读回 300 分并检查当时导出的 ZIP。32 秒版展示了实际发送请求和操作游戏的过程。

## 通过 Codex 安装

> 请按照 https://github.com/ta-061/skydive-bridge 的 INSTALL.md 为本机 Codex 安装此技能。保留现有版本。只检查设置，不要启动 Skydive 或发送任务。

[INSTALL.md](../INSTALL.md) · [Demo](../examples/QuoteLab)

## 先预览，不发送

需要 macOS 26 或更高版本以及 Xcode 或 Apple 命令行工具。在项目目录中运行以下命令。

```sh
./tests/run.sh
SKYDIVE_LANG=zh skills/skydive-bridge/scripts/bridge preview <<'TASK'
只使用计算器计算 246 + 137，仅报告结果。不要操作其他应用。
TASK
```

首次运行会在本地编译 Swift 代码。预览仅显示指令，不会启动 Skydive、查询任务数据库或发送任务。

## 安装与使用

运行 `./install.sh`。默认安装目录为 `~/.codex/skills/skydive-bridge`，不会覆盖已有目录。新建 Codex 对话后，可以先这样询问。

> 使用 $skydive-bridge 检查是否就绪。不要启动应用。

实际使用前请[设置 Skydive](https://help.openai.com/en/articles/20001745-using-skydive-on-mac-and-windows)，检查宿主应用的辅助功能权限，打开文本输入框。隐藏敏感窗口，确认麦克风状态，并在操作时留意屏幕。运行可能消耗账户额度。当前源码版收到报告后，若仍为同一空闲进程且没有草稿或其他任务，将尝试正常退出 Skydive。使用 `--keep-open` 可保持应用打开。鼠标短暂停顿不会重复发送任务。

> 使用 $skydive-bridge 在计算器中计算 246 + 137，保留结果。不要操作其他应用。

在技能目录中使用 `scripts/bridge status` 检查状态。`run` 从标准输入读取一行任务，最多 800 个 UTF-16 单元。`run --launch` 允许启动应用。`reported` 表示收到了成功报告，请自行核对屏幕上的结果是否为 383。若结果不明确，请用自己的任务编号执行 `resume ID` 查询，不要重发。只有确认任务已经停止并检查实际影响后，才可用 `release ID --reviewed` 解除本地保留。此命令不会取消操作。

消息和报告指令支持五种语言。各语言的实际界面标签和任务发送尚未全部实测。客户端内部数据库格式可能发生变化。请阅读[安全说明](../SECURITY.md)。
