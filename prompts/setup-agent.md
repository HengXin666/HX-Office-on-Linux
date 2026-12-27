# 让 Agent 帮你在 Linux 上装好 Microsoft Office

把下面整段交给你的编码 Agent (Claude Code, Codex, Cursor 等). 它会一步步做, 遇到要你决定或要你登录的地方会停下来问

---

你要在这台 Linux 机器上把用户自己合法持有的 Microsoft Office 装好并调好, 用 TuxOffice 运行时和 https://github.com/HengXin666/HX-Office-on-Linux 这个仓库. 先完整读一遍仓库的 README.md 和 AGENTS.md

规则 (每一步都适用):

1. 不在用户正在用的桌面上开任何 Wine 或 Office 窗口, 不截用户的屏幕. 需要看图形效果时, 用仓库的 `scripts/test-display.sh`: `copy` 复制前缀, `start` 起隐藏虚拟屏, `run <命令>` 在它上面跑, `shot <文件>` 截它, `stop` 停, `clean` 删副本. 唯一的例外是第 4 步用户自己登录激活, 那一步由用户自己点开
2. 停进程只停自己起的, 按记下的 PID 或 `test-display.sh stop`; 不用宽泛的 `pkill -f` 模式 (它可能匹配到你自己的 shell)
3. 不下载非官方的 Office 安装包或镜像, 不用密钥生成器, KMS, 转批量许可或任何激活绕过. Office 只从微软 CDN 装 (`tuxoffice install`), 只用用户的微软账户登录激活
4. 改用户真实的 Wine 前缀和启动器之前先备份 (`install.sh` 会做), 做完告诉用户撤销命令
5. 同一个错误出现两次就停下, 把现象和你试过的东西告诉用户

步骤:

1. 了解环境: 发行版, 桌面和会话类型 (`echo $XDG_SESSION_TYPE`), 显卡, 各屏缩放, 内核是否有 `/dev/ntsync`. 问用户手上是哪个 Office 版本和许可证. 批量许可版 (LTSC, `*Volume`) 在 Wine 下不能激活, 直接告诉用户, 不要继续
2. 装 TuxOffice: 按它的发布页用发行版的包或官方脚本, 然后以普通用户 `tuxoffice setup`
3. 装 Office: `tuxoffice install` (Microsoft 365 默认; 零售版 2021 / 2024 请用户先在 https://setup.office.com 把密钥兑换到账户)
4. 激活: 请用户自己运行 `tuxoffice run word` 并用微软账户登录; 等用户确认 Word 显示已激活再继续
5. 装本仓库: 前缀或运行时不在默认位置就先写 `~/.config/ms-office/env` (见 docs/config.md); 跑 `scripts/install.sh --dry-run` 给用户看, 用户同意后跑 `scripts/install.sh`, 记下它打印的撤销命令
6. 在隐藏屏上验证, 然后 `test-display.sh clean`:
   - `test-display.sh copy && test-display.sh start`
   - `test-display.sh run ms-office word`, 等窗口出现
   - `test-display.sh run xwininfo -root -children` 里不应再有深度 32 的 Office 阴影窗口 (`xwininfo -id <窗口>` 看 Depth)
   - `test-display.sh run xprop -id <窗口> WM_CLASS` 查, Word 应是 `steam_app_ms-office-word`
   - `test-display.sh shot /tmp/check.png` 看一眼截图
7. 告诉用户: 装了什么, 验证结果, 撤销命令, 已知问题 (README 里的那节)
