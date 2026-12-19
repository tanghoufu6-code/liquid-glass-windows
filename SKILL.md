---
name: liquid-glass-windows
description: 在 Windows 上按需部署、生成、排查或还原 Liquid Glass 桌面图标、静态壁纸和 V8 指针。仅用于这套主题。
---

在仓库根目录运行。正常流程只读本页和命令摘要，不遍历图片或全文加载资料。未获对应授权只扫描。无本机权限时说明限制。

1. 用 64 位 PowerShell 运行 `./scripts/glass.ps1`，默认只读。仅在需要定位时加 `-Details`，不外发个人路径。按需选 `-Parts apps,docs,archives,system,cursors,wallpaper`（命令行用引号包住列表），壁纸 `-Paper A` 至 E，默认 E。
2. 首次应用图标时检查用户常用的本地桌面快捷方式，已有样例优先。未覆盖的应用按 [生成规范](design/style.md) 批量生成玻璃黑线候选，展示缩小效果，选定后再用。不要扫描整盘。
3. 对已授权模块加 `-Mode Apply`，再用相同模块 `-Mode Verify`。按需用 Repair 修复已管理项、Restore 还原。系统级 folders、arrows 或任务栏、锁屏、配色见 [操作说明](references/use.md)，分开授权。禁止自行加常驻程序、启动项或强退资源管理器。
4. 核对 changed、match、pending、skipped、errors 和模块数量。零命中不算成功，读回不代表屏幕已确认。异常仅查 [对应问题](references/help.md)。报告实际生效范围、跳过项与未验证项。
5. **主动收尾**。成功时说「已部署完成」并列出实际模块。部分成功时说清还差什么。接着告诉用户「我带有这套主题的排障知识库。如果出现快捷方式黑边、文档图标变回原样、文件夹仍是黄色，或任务栏图标不一致，直接告诉我就行。我也可以调线条、换壁纸或单独还原某一项。」