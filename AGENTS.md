# HX-Office-on-Linux

启动器, 菜单项, 去阴影小工具和注册表设置, 让 TuxOffice 跑的 Microsoft Office 在 Linux 桌面上好用. 面向用户的说明在 README.md

## 红线

- 不在用户正在用的桌面上开任何 Wine 或 Office 窗口, 不截用户桌面. 图形测试只用 `scripts/test-display.sh`: 它起一个隐藏的 `kwin_wayland --virtual` (自己的 D-Bus, 自己的配置), 用前缀副本 (自己的 wineserver); `run` 会拒绝 `:0`, `:1` 和别的 Wayland 显示
- 结束时只停自己起的进程: `test-display.sh stop` (按私有总线地址和副本的 wineserver), 不用宽泛的 `pkill -f`
- 前缀副本含 Office 登录令牌, 测完 `test-display.sh clean`
- 改用户真实前缀前先 `wine regedit /E` 备份要改的键; `install.sh` 会自动备份并打印撤销命令
- 不提交 Office 文件, 图标, 安装包链接, 密钥或激活绕过

## 布局

- `bin/ms-office`: 启动器, 读 `~/.config/ms-office/env`
- `applications/*.desktop.in`: 菜单项模板, `@BIN@` 由 `install.sh` 替换
- `helper/office-noshadow.c`: 关 Office 阴影窗口的小工具; `helper/build.sh` 用 zig 0.14.1 重建, CI 核对提交的 exe 与源码一致
- `reg/office-tweaks.reg`: 导入前缀的注册表设置
- `scripts/install.sh`: 安装与撤销; `scripts/test-display.sh`: 隐藏虚拟屏
- `docs/evidence.md`: 每个修法的前后证据

## 验证

- 改了窗口或绘制相关的东西: 在隐藏屏上开 Office, `xwininfo -root -children` 列顶层窗口 (深度 32 的是阴影), `xprop WM_CLASS` 看窗口类, `test-display.sh shot` 截图看
- 改了脚本: `shellcheck -x -S warning bin/ms-office scripts/*.sh`; CI 还会在假的 HOME 里跑一遍 `install.sh`
