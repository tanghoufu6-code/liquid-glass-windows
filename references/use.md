# 操作与还原

仅在 Windows 11 本机解压完整仓库。先审阅脚本，用 64 位 PowerShell 在根目录运行。遵守组织策略，不永久调整执行策略。不要并发运行。以下示例按需选用。

```powershell
./scripts/glass.ps1 -Details
./scripts/glass.ps1 -Mode Apply
./scripts/glass.ps1 -Mode Verify
./scripts/glass.ps1 -Mode Repair -Parts 'apps,pins,docs,archives'
./scripts/login.ps1 -Action Status
```

默认包含 apps（个人和公共桌面）、pins（已有任务栏 .lnk）、docs、archives、system（此电脑和回收站）、special（个人根目录与库）、cursors（V8）、wallpaper（默认 E，另选如 -Paper C）。可用 -Parts 'apps,docs' 限定范围。多屏独立壁纸、幻灯片和聚焦应跳过 wallpaper，单一路径不能恢复这些模式。

公共快捷方式影响其他账户，图标位于当前用户目录。多人共用设备请加 -PersonalOnly；无权修改的公共入口应保留并报告。不要提升权限执行用户目录内的快捷方式。图标按目标和名称匹配，先核对 -Details；冲突时跳过该模块或单独处理。文件只改已识别 ProgID 的 DefaultIcon，不改 UserChoice。

## 登录维护

对图标模块执行 Apply 时默认随部署注册。任务名 LiquidGlass-Icons-加当前用户 SID，使用 Windows 任务计划程序、当前交互式用户普通权限。登录后延迟 45 秒，单次运行，最长 2 分钟。无需联网、Codex 或原下载目录。脚本、ICO 副本和 last-repair.json 在 %LOCALAPPDATA%\LiquidGlassTheme 下。Status 查看注册信息及最近一次结果，不能以 Ready 推断运行成功。

只处理已管理的应用入口、固定快捷方式、文件类型和系统图标。只修复原值、匹配的程序默认图标或 WPS 图标库等已知回退。目标或参数变化、改用其他程序、用户另选图标、权限不足时跳过或报告。全机 3、4、29 仅检测，machineReview 非空时由用户授权管理员修复。不会在后台反复改变壁纸或鼠标。

- 不注册时在 Apply 加 `-NoLoginRepair`。它不删除已有任务。
- 关闭用 `./scripts/login.ps1 -Action Remove`。后续 Apply 要继续带 -NoLoginRepair。重新启用用 `./scripts/login.ps1 -Action Install`。
- 只管理本项目同一用户专属任务。旧版独立 WPS 维护任务不会自动删除，发现重复先告知用户。

## 系统级设置与人工确认

- folders、arrows 单独运行。经用户确认后，在管理员会话运行 `./scripts/glass.ps1 -Parts 'folders,arrows' -Mode Apply`，再用相同参数 Verify。影响所有账户，隐藏小箭头会降低快捷方式辨识度。使用 Shell Icons 3、4、29，资源和备份在 %ProgramFiles%\LiquidGlassTheme。系统更新可能改变效果。不替换系统 DLL。
- 任务栏先记录固定顺序。若启动后回退，从有效入口复制临时桌面快捷方式，保留目标、应用身份和参数，图标指向持久 ICO。由用户确认取消旧固定、从临时入口启动并重新固定，复核关闭与启动状态后才清理自己创建的临时入口。绝不删用户原快捷方式，不直接编辑 Taskband。商店应用未提供可改入口时保留原项。手动重固定需手动还原。
- 在设置 → 个性化 → 颜色选择冰蓝 #87D4FA。锁屏界面选择同一张静态图。记录原选择，恢复时在设置中改回。

## 还原

先关闭维护，再在普通会话执行 `./scripts/glass.ps1 -Mode Restore`。部分还原加原 -Parts。管理员范围另用 `./scripts/glass.ps1 -Mode Restore -Parts 'folders,arrows'`。只撤销仍匹配的设置，保留用户后来改动。最后一个已管理图标还原时自动移除此版维护任务。检查跳过项、重新打开的应用与真实图标。

首次写入前保存原值。state.xml、previous 与快捷方式参数只留在本机，勿上传或交换。失败时按模块还原，不要先删资源。原应用卸载、手动重固定、锁屏与强调色需另处理。
