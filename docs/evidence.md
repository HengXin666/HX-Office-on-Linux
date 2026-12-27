# 证据

每个修法的前后对比. 全部在隐藏的虚拟屏上测: `kwin_wayland --virtual --xwayland` (自己的 D-Bus 和配置), 2259x1271 逻辑像素, 1.7 倍缩放, Office 跑在用户前缀的一份副本上. 这个虚拟屏没有显卡输出, 合成器用软件渲染, 所以 CPU 数字只能在同一环境里前后比较, 不代表真机上的绝对值

测试日期 2026-12-27, Office 家庭和学生版 2021 (16.0.20131), TuxOffice 0.2.3 (Wine 11.0)

## 1. 阴影窗口 (线和缺块)

`xwininfo -root -children` 列出的深度 32 (透明) 顶层窗口, 都属于 Office:

| 场景 | 深度 32 窗口 | 说明 |
| --- | --- | --- |
| 修前, 只开 Word, 还原和最大化 | 3 | 右侧 8x1636 光晕, 底部 2896x8 光晕, 功能区下 2876x10 `DropShadowTop` |
| 修前, Word + Excel + PowerPoint | 2 | Word 的两条光晕; 没有 `DropShadowTop`, 推测是副本里系统阴影已被前一轮实验关掉 |
| 只关系统阴影 (`SPI_SETDROPSHADOW`), 只开 Word | 还原 2, 最大化 0 | `DropShadowTop` 消失, 两条光晕还在 |
| 修后, 启动器带 `office-noshadow.exe`, 三个应用都开 | 0 | |

在用户真实桌面上只读查过一次 (不开新窗口): Word 有 5 个这样的窗口 (四条 8px 光晕 + `DropShadowTop`). 隐藏屏上少了左侧和上侧两条, 原因没查 (推测和窗口贴着屏幕左上角有关)

右下角放大对比 (左: 修前, 状态栏右下有一圈投影; 右: 修后):

![修前修后](line-compare.png)

## 2. 窗口类 (任务栏分组)

`xprop WM_CLASS`, Word, Excel, PowerPoint 各开一个:

| | Word | Excel | PowerPoint |
| --- | --- | --- | --- |
| 修前 | `steam_proton` | `steam_proton` | `steam_proton` |
| 修后 | `steam_app_ms-office-word` | `steam_app_ms-office-excel` | `steam_app_ms-office-powerpoint` |

三个应用各是独立进程 (不同 `_NET_WM_PID`), 修前也是; 修前只是任务栏按同一个类把它们合成了一项

## 3. 滚动时的 CPU

打开一份 83 页的 RTF, 用 `xdotool` 发 200 次滚轮 (间隔 15 ms, 约 3 秒), 记 WINWORD.EXE 在这段时间和之后静下来之前用掉的 CPU 秒数. 每种设置新起一次虚拟屏, 跑 3 遍

| 设置 | WINWORD CPU 秒 (3 遍) | 平均 | 相对基线 |
| --- | --- | --- | --- |
| 基线: 硬件加速开 (DXVK) | 2.68, 3.23, 2.83 | 2.91 | |
| 关硬件加速 (`DisableHardwareAcceleration=1`) | 2.45, 2.59, 2.64 | 2.56 | -12% |
| wined3d 代替 DXVK (`TUXOFFICE_GRAPHICS=builtin`) | 3.14, 3.55, 3.48 | 3.39 | +16% |
| 硬件加速开, 关诊断日志 (`EnableLogging=0`) | 2.52, 2.65, 2.68 | 2.62 | -10% |

Xwayland 和 KWin 在每种设置下都只有 0.1 到 0.17 秒, 差别在 Office 自己. 两项一起开 (仓库的默认) 没有单独测. 3 遍样本少, 相差 10% 左右只能算方向, 不是精确值; 软件渲染下关掉 DXVK 的收益在真显卡上可能更小

诊断日志: 用户的真实前缀里 `EnableLogging` 是 1, 当天 `%TEMP%` 里的 Office 日志有 121 MB

## 怎么复现

```bash
scripts/test-display.sh copy && scripts/test-display.sh start
scripts/test-display.sh run ms-office word
scripts/test-display.sh run xwininfo -root -children
scripts/test-display.sh run sh -c 'for w in $(xdotool search --class steam_app); do xprop -id $w WM_CLASS; done'
scripts/test-display.sh clean
```
