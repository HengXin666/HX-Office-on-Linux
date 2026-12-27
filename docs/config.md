# 设置

启动器 `ms-office` 和 `scripts/install.sh` 都先读 `~/.config/ms-office/env` (可用 `MS_OFFICE_CONF` 换路径), 它是一段 bash, 只写变量

| 变量 | 默认 | 作用 |
| --- | --- | --- |
| `MS_OFFICE_PREFIX` | `$TUXOFFICE_HOME/prefixes/office` | Office 所在的 Wine 前缀 |
| `TUXOFFICE_HOME` | `~/.local/share/tuxoffice` | TuxOffice 的数据目录 (缓存, DPI 记录) |
| `TUXOFFICE_SYSTEM_RUNNER` | `/usr/lib/tuxoffice/runner` | 运行时目录, 里面有 `bin/wine` |
| `MS_OFFICE_TUXOFFICE` | `PATH` 里的 `tuxoffice` | `tuxoffice` 脚本 |
| `MS_OFFICE_EXTRA_PATH` | 空 | 追加到 `PATH` 前面的目录 (如自带的 7z) |
| `TUXOFFICE_SCALE` | KDE 主屏缩放 | Wine DPI = 96 × 它 |
| `MS_OFFICE_GRAPHICS` | `x11` | `x11` 或 `wayland`, 只在前缀里没有 Windows 进程时切换 |
| `MS_OFFICE_SHADOWS` | `0` | `1` 保留 Office 的阴影窗口 |
| `MS_OFFICE_KEEPALIVE` | `1` | 留一个 `ping` 进程, 免得 ClickToRun 服务在两次打开之间退出 |
| `MS_OFFICE_BIN_DIR` | `~/.local/bin` | `install.sh` 把启动器装到哪里 |

例: 运行时解包在自己的目录, 前缀不在默认位置

```bash
R=$HOME/.local/share/wine-office-runtime
MS_OFFICE_PREFIX=$HOME/.local/share/wine-office
TUXOFFICE_HOME=$R/tuxhome
TUXOFFICE_SYSTEM_RUNNER=$R/tux/usr/lib/tuxoffice/runner
MS_OFFICE_TUXOFFICE=$R/tuxp/tuxoffice/tuxoffice
MS_OFFICE_EXTRA_PATH=$R/bin
TUXOFFICE_SCALE=1.7
```
