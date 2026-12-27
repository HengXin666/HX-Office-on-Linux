# HX-Office-on-Linux

在 Linux 桌面上直接跑正版 Microsoft Office (Word, Excel, PowerPoint): 不用虚拟机, 不用远程桌面. Office 的 x86-64 代码直接在 CPU 上跑, Windows 接口由 [TuxOffice](https://github.com/RohanBhattacharyya/TuxOffice) 的 Wine 运行时 (基于 Valve Proton Wine 与 Bottles Soda 的 Office 补丁) 回答

这个仓库是一套「装好之后更好用」的层: 一个启动器, 三个菜单项, 一个小工具和两条注册表设置, 修掉三个日常问题:

| 问题 | 原因 | 修法 |
| --- | --- | --- |
| 窗口四周和功能区下面有线或缺块, 最大化后不跟着走 | Office 用 5 个独立的透明窗口画阴影 (四条 8px 光晕 + 功能区下的 `DropShadowTop`). Wine X11 驱动把它们做成 override-redirect 的顶层 X 窗口, 在 Xwayland 上由合成器各自摆放, 在 NVIDIA 等环境下画成黑线 | `office-noshadow.exe` 关掉系统阴影 (去掉 `DropShadowTop`), 并给每个 Office 框架发 `WM_MSO / OMFRAMEENABLESHADOW = 0` (去掉四条光晕). 窗口不存在, 线就不会出现 |
| Word, Excel, PowerPoint 在任务栏挤成一个通用图标, 窗口叠在一起, 像不能多开 | 运行时给每个 X11 窗口的 `WM_CLASS` 都是 `steam_proton` (没设 `SteamAppId` 时的默认值), Plasma 等任务栏按它分组 | 启动器按应用设 `SteamAppId=ms-office-<app>`, 窗口类变成 `steam_app_ms-office-<app>`; 菜单项写上对应的 `StartupWMClass` |
| 卡顿 | Office 诊断日志开着时每次会话往 `%TEMP%` 写上百 MB; 硬件加速走 DXVK, 在 HiDPI 的 Xwayland 上反复重建交换链 | 注册表关掉 `EnableLogging` 和硬件加速 (`DisableHardwareAcceleration=1`) |

修法都在隐藏的虚拟屏上验证过, 数据见 [docs/evidence.md](docs/evidence.md)

## 适用范围

测过的组合 (2026-12):

| 项目 | 版本 |
| --- | --- |
| Office | Office 家庭和学生版 2021 零售版 (Click-to-Run, 16.0.20131), 用持有该许可证的微软账户登录激活 |
| 运行时 | TuxOffice 0.2.3 (Wine 11.0, 自带修过的 DXVK, 已启用 ntsync) |
| 系统 | Arch Linux, 内核 7.3 (`/dev/ntsync` 存在) |
| 桌面 | KDE Plasma 6.8 Wayland, KWin 6.8.4, Xwayland 26.1 |
| 显卡与缩放 | NVIDIA RTX 4080 (nvidia-open 620.85), 4K 屏 1.7 倍 + 笔记本屏 1.5 倍 |

能用的版本: TuxOffice 支持的 Click-to-Run Office, 包括 Microsoft 365 应用, Office 2021 / 2024 零售版 (Home & Student, Home & Business, Professional). 关键是能用微软账户登录激活 (vNext 许可).

不能用的版本:

- 批量许可版 (LTSC 2021 / 2024, `ProPlus*Volume`, 网上卖的便宜 "LTSC 密钥"): 只能走 Windows 软件保护平台 (KMS / MAK) 激活, Wine 没有这套服务
- MSI 安装的老版本 (2016 以前): 不是 Click-to-Run, 这套运行时没测过

这里不提供 Office 安装包, 镜像链接, 密钥或任何激活绕过. 你需要自己合法持有的 Office 许可证, 从微软官方渠道安装

## 安装

### 1. 装 TuxOffice 与 Office

按 [TuxOffice 发布页](https://github.com/RohanBhattacharyya/TuxOffice/releases) 安装运行时 (Arch 用 `pacman -U tuxoffice-*.pkg.tar.zst`, 也有 deb / rpm 和一键脚本), 然后以普通用户运行:

```bash
tuxoffice setup
tuxoffice install    # 从微软 CDN 下载并安装 Office (Click-to-Run)
tuxoffice run word   # 第一次打开, 用持有许可证的微软账户登录激活
```

零售版 2021 / 2024: 先在 <https://setup.office.com> 把密钥兑换到你的微软账户, 不要在 Office 里输入密钥 (那条路径要 Windows 软件保护平台), 直接登录账户激活

### 2. 装本仓库

```bash
git clone https://github.com/HengXin666/HX-Office-on-Linux.git
cd HX-Office-on-Linux
scripts/install.sh --dry-run   # 先看会改什么
scripts/install.sh
```

`install.sh` 做的事:

1. 检查运行时, 前缀和 Office 是否在; Office 开着就停下
2. 备份: 旧的启动器和菜单项, 以及要改的注册表键 (`wine regedit /E`) 存进 `~/.local/state/ms-office/backup-<时间>/`
3. 装 `~/.local/bin/ms-office`, 三个菜单项, 从你自己装的 Office 里提取图标
4. 把 `office-noshadow.exe` 放进前缀的 `C:\ms-office\`, 导入 [`reg/office-tweaks.reg`](reg/office-tweaks.reg)

撤销: `scripts/install.sh --restore ~/.local/state/ms-office/backup-<时间>`

前缀或运行时不在 TuxOffice 默认位置时, 写 `~/.config/ms-office/env`, 见 [docs/config.md](docs/config.md)

### 3. 用

```bash
ms-office word ~/文档/报告.docx
ms-office excel
ms-office powerpoint 演示.pptx
```

菜单里的 Microsoft Word / Excel / PowerPoint 和文件关联也走这个启动器. 想保留 Office 阴影: `MS_OFFICE_SHADOWS=1 ms-office word`

## HiDPI, Wayland 与 NVIDIA

- 默认用 Wine 的 X11 驱动跑在 Xwayland 上. Wine 原生 Wayland 驱动在这台机器上有菜单和点击偏移; 想试: `MS_OFFICE_GRAPHICS=wayland ms-office word` (只有前缀里没有 Office 进程时才能切换, 下次启动自动回到 x11)
- 缩放: TuxOffice 按 `TUXOFFICE_SCALE` (或 KDE 主屏缩放) 设 Wine 的 DPI (1.7 倍 = 163 DPI), Office 按物理分辨率绘制, 字是清楚的. 多屏缩放不同时, 以主屏为准
- Plasma 的「旧版 X11 应用程序」缩放设成「由应用程序自行缩放」(默认), 否则 Xwayland 会把 Office 放大成模糊的
- NVIDIA: 关掉 Office 硬件加速后, Office 界面不再走 DXVK; 想要回来, 删掉注册表 `HKCU\Software\Microsoft\Office\16.0\Common\Graphics` 下的 `DisableHardwareAcceleration`
- 同步: 内核有 `/dev/ntsync` 时运行时自动用 ntsync, 不需要设 `WINEFSYNC`

## 已知问题

- Office 自动更新可能装上 Wine 还没跟上的新版本. 想固定版本: 文件 → 帐户 → 更新选项 → 禁用更新
- 关掉阴影后, Office 窗口没有投影边, 和 Windows 上关掉「在窗口下显示阴影」一样
- 由 Word 拉起的 Excel 等嵌入程序会继承 Word 的环境, 可能在任务栏上算作 Word (推测, 未测)
- 登录激活需要 Office 的网页登录窗口能显示; 偶尔空白时, 用 `MS_OFFICE_GRAPHICS=wayland` 打开一次登录

## 给 Agent 用

想让自己的编码 Agent (Claude Code, Codex, Cursor 等) 帮你装, 把 [prompts/setup-agent.md](prompts/setup-agent.md) 交给它. 仓库根目录的 [AGENTS.md](AGENTS.md) 是改这个仓库时的规则. 两份都要求: 所有图形测试只在隐藏虚拟屏和前缀副本上做 ([scripts/test-display.sh](scripts/test-display.sh)), 不在你正在用的桌面上开窗口

## 许可

本仓库的脚本和代码用 MIT 许可. Microsoft Office, Word, Excel, PowerPoint 是微软的商标; 本仓库与微软和 TuxOffice 无关
