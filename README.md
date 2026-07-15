# Astreo / LUNI Ghostty 2.7.0

一套面向 macOS 的 Ghostty + Starship + Zsh 工作终端配置

- 冷白、银灰：研究设施与公开工程界面；
- 近黑蓝：深空、功能内层与夜间工作状态；
- 黄绿色：光标、就绪、搜索和行动节点；
- 冰青、蓝色：路径、命令、数据通道与 Git；
- 紫色、灰粉：深层状态、替换模式与较私人的光谱层。

## 闭合深空状态舱

- 固定状态层重构为四行完整外框：独立顶边、两行内容和独立底边，真正把状态舱整体包起来。
- 不再使用百分比 `width`、对齐区和超长硬编码横线等待 tmux 裁切；每行按实际 `window_width` 计算重复 cell，四角与左右边框固定保留。
- 112/82/52 列三档主动降低信息密度，并在 132 列增加天文扩展；52、64、72、82、90、112、120、131、132、160 列均由原生 tmux 注入长字段验证。
- 132 列以上在 TIME 本地时钟前加入六位实时 UTC 儒略日期；每秒用 tmux 内建格式换算，不启动常驻或周期性外部进程。
- 窄档不再把 pane/交互状态压成无上下文的 `CELL` 和孤立绿点：单 pane 显示 `OBS CELL`，分屏后才显示有定位意义的 `CELL n`，下一行固定显示 `EXIT n · ● READY`。
- 状态语言统一为 `INSTRUMENT`、`EVIDENCE`、`OBSERVATION CELL`、`OPERATOR CHANNEL`；TIME 专用于时钟，OBS 专用于工作舱。
- 响应式标签只做同源缩写：`INSTRUMENT→INST`、`EVIDENCE→EVID`、`OPERATOR CHANNEL→OP CH`；不再用 `SYS/VCS/INPUT` 改变字段语义，空余宽度优先还给数据。
- 普通 TIME 在所有宽度统一显示秒；ARCHIVE 三档顶轨都以粉色 `ARCHIVE/ARCH/ARC HH:MM:SS` 替代 TIME。历史日期和时间从 `top_line_time` 的完整历史时间字符串中提取，不再使用会被外层 strftime 误替换成当前时钟的 `%H/%M/%S`；132 列以上使用深色 JD/TIME 标签和分隔符、粉色数值，拖动时三者一起回溯。第三行以 `MEMORY TRACE/TRACE [position/limit]` 承载历史位置，pane 内容区的 tmux 原生旧提示被关闭，也不读取或暴露历史行内容。
- short LOC 改为从 `~/…/` 或 `/…/` 坐标锚点指向仓库与当前 leaf，并在超长时同时保留两端。
- Conda 明确显示为 `CONDA <name> · PY <version>`，包括 base；窄档优先保留环境名与 Python。
- 移除 Codex/Claude 等工具专属检测，终端人格不再依赖外部 CLI，也不需要额外进程树轮询。
- 使用 tmux 原生 `destroy-unattached on` 管理 workcell 生命周期，并在 launcher/安装器中安全清理旧版遗留的 detached `workcell-*`。
- launcher 每次创建终端前都会显式重新加载配置，不再受 tmux `-f` 只在 server 首次启动时读取的限制。
- Ghostty 命令面板进一步采用设施控制、观测表面、校准网格、封闭输入通道等角色化操作语言。
- LUNI Shell 层现在只作用于 Ghostty 和隔离状态舱；macOS Terminal.app、IDE 与 SSH 恢复各自原生 prompt，不再继承早期完整皮肤。
- prompt 遥测将所有 pane option 合并为一次 tmux 写入，状态不变时完全跳过 tmux client 与 refresh；Git 同步收敛为两个稳定的 porcelain v2 查询。实机回归从约 161–166 ms/prompt 降至约 14.3 ms/prompt。
- 重复 reload 不再扩张 `terminal-features` server array；重复安装相同内容也不会产生新备份，避免长期配置和磁盘增长。

```text
╭─ [ LUNI ] ─◆─ ASTREO // DEEP-SPACE SYSTEMS ─ JD 2461236.365800 · TIME 07-15 · 11:46:08 ─╮
│ INSTRUMENT CONDA research · PY 3.13.5                    OBSERVATION CELL │
│ ◆ EVIDENCE BRANCH main +2 ~1 ?1                    ΔT 4.8s · ● READY │
╰─ LOC ~/Projects/astreo-luni-ghostty/shell ──────────── OPERATOR CHANNEL ─╯

[ INPUT ] ❯
```
### Light — Ceramic Workcell

- 背景为低眩光陶瓷白 `#E8EAE4`，不是纯白。
- 文字和 ANSI 色改为适合浅底的深色工业颜料。
- 黄绿色集中在光标、LUNI 身份块、输入通道、搜索与可执行状态，不铺满界面。

### Dark — Deep Workcell

- 背景为近黑蓝石墨 `#090C11`。
- 与浅色模式保持同一套颜色语义，只改变亮度和对比度。
- macOS 原生界面跟随系统外观；标签式终端标题栏由当前终端背景亮度决定。

## 安装

先运行包级自检：

```sh
./self-check.sh
```

安装 Ghostty 层：

```sh
./install.sh
```

安装 Starship、命令语法着色、tmux，并启用固定状态舱：

```sh
./install-shell.sh --fixed-dashboard --install-deps
exec zsh
```

最后诊断实际生效状态：

```sh
./diagnose-shell.sh
```

安装器只在最终内容确实变化时备份被修改的文件；相同版本重复安装不会生成空转备份。Ghostty 层安装在 `~/.config/ghostty/astreo-luni/` 命名空间中，不删除用户自己的 `profiles/`、`assets/` 或 `optional/` 目录。固定状态舱使用独立 tmux socket，不加载 `~/.tmux.conf`，也不会改动用户已有的 tmux server。

如果 Miniconda 在安装 LUNI 之后加入 `.zshrc`，它可能重新显示 `(base)`。安装脚本会执行：

```sh
conda config --set changeps1 false
```

这只关闭 Conda 对提示符的重复改写，环境仍可正常使用；`base` 与命名环境都会在固定 `INSTRUMENT` 区显示为 `CONDA name · PY version`。如果不需要自动激活 base，可另外执行：

```sh
conda config --set auto_activate false
```

## 本机覆盖

安装器会在 Astreo/LUNI 配置之后可选加载：

```text
~/.config/ghostty/astreo-luni.local.ghostty
```

可在这里覆盖字号、透明度或启用可选模块，升级时不会被删除。例如：

```ini
font-size = 15
background-opacity = 1
config-file = astreo-luni/optional/astronomy-watermark-dark.ghostty
```

## 其他 Prompt 模式

恢复 2.4 系列的完整滚屏式仪表盘：

```sh
./install-shell.sh --classic-prompt
exec zsh
```

保留独立 workdir、状态线、分隔线和输入区，但减少运行时模块：

```sh
./install-shell.sh --compact-prompt
exec zsh
```

## 命令输入语义

```text
python train.py --config config.toml -v 2> errors.log
^^^^^^ neutral  subdued  neutral     subdued violet neutral
```

- 命令：冰青，通常加粗；
- 普通参数与路径：默认银灰/石墨色；
- `-v`、`--config`：较暗结构色；
- 字符串：工程绿；
- 变量赋值与算术：黄；
- 重定向与替换：紫；
- 分隔符与注释：低亮度灰；
- 无效命令与未闭合语法：红。

## 字体

- Ghostty 字符网格：Cascadia Code，启用常见编程连字；
- Ghostty 原生窗口和标签标题：Cascadia Mono；
- Cursor / VS Code 示例：`editor/cursor-vscode-settings.json`。

同一个终端字符网格无法根据“Prompt UI”与“代码输入”动态切换字体，因此 Starship、命令行和终端内编辑器共享 Cascadia Code；真正的原生窗口 UI 使用 Cascadia Mono。

## 可选天文纹理

轨道、观测节点与工程网格默认关闭。通过 `astreo-luni.local.ghostty` 启用：

```ini
config-file = astreo-luni/optional/astronomy-watermark-light.ghostty
```

或：

```ini
config-file = astreo-luni/optional/astronomy-watermark-dark.ghostty
```

它们保持低不透明度，不含人物、可读企业标识、大面积星云或霓虹动画。

## macOS 快捷操作

- `Cmd + \``：全局设施控制台；
- `Cmd + Shift + P`：Ghostty 命令面板；
- `Cmd + Shift + Enter`：聚焦/恢复当前分屏；
- `Cmd + Shift + Up/Down`：在 Shell Prompt 之间跳转；
- `Cmd + Shift + O`：切换透明/不透明；
- `Cmd + Shift + R`：冻结/恢复当前终端输入；
- `Cmd + Shift + E`：把完整滚屏写入临时文件并用系统文本编辑器打开。

命令面板包含 LUNI 命名的工作单元重命名、分屏均衡、配置打开与重载等操作。固定状态舱中滚屏由 tmux 管理，使用 `luni-log` 导出完整历史；普通模式仍使用 `Cmd + Shift + E`。

## 验证范围

`self-check.sh` 检查 Shell/Zsh 语法、三套 Starship Prompt、固定状态舱结构与隔离、Ghostty include 图、主题与 ANSI 0–15、命令面板及平台边界。Starship、tmux 与 Ghostty 可用时还会分别运行原生解析；完整记录见 `SELF-CHECK-REPORT.md`。
