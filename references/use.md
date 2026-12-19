# 使用与还原

仅 Windows 11 私人预览。解压完整包，检查脚本来源，使用 64 位 PowerShell 进入项目根目录。系统限制执行时遵守本机策略，可对可信本地脚本使用单次进程 `powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\scripts\glass.ps1`，不永久更改策略。不要并发部署。

```powershell
./scripts/glass.ps1 -Parts 'apps,docs' -Details
./scripts/glass.ps1 -Parts 'apps,docs' -Mode Apply
./scripts/glass.ps1 -Parts 'apps,docs' -Mode Verify
./scripts/glass.ps1 -Parts 'docs' -Mode Repair
./scripts/glass.ps1 -Parts 'apps,docs' -Mode Restore
```

不指定 Parts 时包括 apps、docs、archives、system、cursors、wallpaper。壁纸默认 E，切换示例为 `-Mode Apply -Parts wallpaper -Paper C`。只适用单一静态桌面，不自动恢复幻灯片、聚焦或多屏分别设置。遇到这些环境请先跳过 wallpaper。cursors 使用 V8 全部 17 个角色。apps 按名称匹配当前用户桌面普通 .lnk，先用 Details 确认目标。公共桌面、重解析点、未识别的应用和特殊商店入口可能跳过。docs 和 archives 仅修改已识别 ProgID 的图标，不改默认打开方式。system 处理此电脑和回收站。

首次改动前记录原值，资料在 %LOCALAPPDATA%\LiquidGlassTheme。state.xml 和 previous 含本机路径，留在本机。还原只撤销此工具管理且未另改的值，保留资源和可能的空键。中途失败对同一模块 Restore，检查 skipped 和 errors，勿用他人备份。Verify 只复查已管理项，不代表实机视觉验收。原始文件被移除后不能凭路径恢复。

## 需要单独选择

- folders 与 arrows 分开于用户模块。先 `./scripts/glass.ps1 -Parts 'folders,arrows'`。告知会影响整台电脑所有账户，隐藏箭头会降低区分快捷方式的能力。仅经同意后在管理员 64 位会话运行同样参数加 -Mode Apply，Verify 和 Restore 也要带对应 Parts。文件和还原记录在 %ProgramFiles%\LiquidGlassTheme。经 Explorer 的 Shell Icons 3、4、29 实现，兼容性依赖系统版本，不保证特殊目录。不要替换系统 DLL。
- 任务栏先记下固定顺序。确认用户同意后，用目标应用的有效快捷方式选择玻璃 ICO，固定并重新启动验证。删除临时入口前先验证图标及目标跨重启保留；已有用户快捷方式不得删除。还原时重新固定原入口。
- 在设置 → 个性化 → 颜色选择自定义强调色 #87D4FA，系统可能调整明度。锁屏界面选择图片，浏览到同一张壁纸。先记录原选择，需恢复时在设置中改回。两项与任务栏不受脚本 Restore 管理。