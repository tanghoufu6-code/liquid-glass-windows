# Liquid Glass · Windows

```text
请按 https://github.com/tanghoufu6-code/liquid-glass-windows 的 SKILL.md 为我部署这套主题。
```

**使用要求**　Windows 11 · 本项目最低配置 **Codex Ultra（中）**· 在可信本机环境中审阅项目后，部署期间开启 **完全访问**，完成后恢复原权限。

![冰蓝与浅桃之间，玻璃图标围绕一滴水花](previews/desktop.png)

## 01　轻量，用完即退

**不用让美化软件一直开着。** 图标、指针和静态壁纸由 Windows 直接显示。部署结束，工具就退出，没有额外的主题进程持续占用内存和 CPU。

默认在登录 45 秒后，Windows 计划任务检查一次已应用的图标，修复能识别的重置后退出。无需启动 Codex，也不消耗 AI 额度。可以选择关闭。

## 02　极简，留住玻璃的光

细黑线勾出熟悉的应用，透明浮雕把文档轻轻分开。柔和的光泽替代大块高饱和色，让习惯整齐桌面的人，一眼找到常用的东西。

## 03　省时，少来回调

**你选风格，Codex 负责逐项检查。** 从快捷方式角落的黑边，到子文件夹残留的黄色、任务栏打开后变回原图标，常见问题都写进了首次部署清单。能修的当轮处理，需你确认的集中列出。

> 首图按实机布局重建，文件名与任务栏为示意。免费预览版 · 无需激活 · 可分项还原

---

## 轻轻一层，清楚分明

![黑色细线应用、透明文件夹、拉链、文档与回收站](previews/icons.png)

18 枚应用与入口图标，配套文件夹、压缩包、Word、表格、演示、PDF、图片及系统图标。表格用 S，文稿用 W，演示用 P。未收录的应用先看小尺寸预览，再决定是否替换。

## 指针 V8

![V8 八个代表状态](previews/cursors.png)

从点击、选字到拖动，17 个状态保持冰蓝轮廓。含两枚动态指针，图中展示静态帧。

## 五种水的表情

![从左到右为 A 到 E](previews/papers.png)

[A 静水涟漪](assets/wallpapers/A.png)　[B 琉璃流线](assets/wallpapers/B.png)　[C 晨露](assets/wallpapers/C.png)　[D 浅水天光](assets/wallpapers/D.png)　[E 水花初绽](assets/wallpapers/E.png)

A–D 为 2880 × 1800，E 为 3840 × 2400。配色建议用冰蓝 `#87D4FA`。

## 只改喜欢的部分

也可以直接说「只换鼠标」「保留我的壁纸」或「关闭登录修复」。初次部署会说明涉及的系统改动。隐藏快捷方式箭头和修改全机文件夹默认图标需要管理员确认。部分商店应用、特殊目录和运行中窗口有独立图标，效果以实机检查为准。

<details>
<summary>展开查看项目文件与维护说明</summary>

- [Skill 入口](SKILL.md) · [首次验收清单](references/check.md) · [部署与还原](references/use.md) · [排障知识库](references/help.md)
- [素材库](assets/) · [设计规范](design/style.md) · [生成候选图标](scripts/candidate.ps1)
- [部署脚本](scripts/glass.ps1) · [目录检查](scripts/folders.ps1) · [登录维护](scripts/login.ps1)

</details>

<sub>第三方名称与标志用于识别对应应用。公开浏览不代表授予第三方标志的再分发许可。</sub>
