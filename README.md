# Astreo / LUNI Ghostty 2.7.0

一套面向 macOS 的 Ghostty + Starship + Zsh 工作终端配置。它把星澈的人设转译成可长期使用的界面，而不是把终端做成高饱和科幻展板：

- 冷白、银灰：研究设施与公开工程界面；
- 近黑蓝：深空、功能内层与夜间工作状态；
- 黄绿色：光标、就绪、搜索和行动节点；
- 冰青、蓝色：路径、命令、数据通道与 Git；
- 紫色、灰粉：深层状态、替换模式与较私人的光谱层。

## 2.7.0 闭合深空观测舱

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

## 2.6.1 三轨观测工作舱

- 恢复有明确分层作用的三行闭合边框，固定状态与下方历史输出不再融合。
- 第一行为 LUNI 身份、状态节点与观测时间；第二行为当前工具/智能协作、VCS 证据与输入状态；第三行由 `LOC` 独占。
- 身份标题改为 `ASTREO // DEEP-SPACE SYSTEMS`，恢复黄绿色 LUNI 身份舱和低频轨道节点。
- 移除信息价值很低的常驻 `SYS ZSH`；左区按实际上下文显示 Conda/venv、项目工具链或低亮度 `LOCAL WORKCELL`。
- tmux 直接识别前台 CLI：Codex 显示冰青色 `LINK CODEX // INTELLIGENCE`，Claude 显示紫色 `LINK CLAUDE // INTELLIGENCE`，右侧用对应 `LINK` 节点替代不准确的 `READY`。
- LOC 预计算 full/medium/short 三种路径；窄屏优先保留仓库名和当前叶子目录，底部边框始终闭合。
- 三行使用 72/28、34/40/26 和 88/12 的宽度分区，长环境名、Git 状态和耗时不再相互覆盖。

```text
╭─ [ LUNI ] ─◆─ ASTREO // DEEP-SPACE SYSTEMS                 OBS 07-14 · 18:46 ─╮
│ ENV research · PY 3.14       VCS BRANCH main +2 ~1 ?1          ● READY │
╰─ LOC ~/Projects/astreo-luni-ghostty/shell ───────────────╯

[ INPUT ] ❯
```

## 2.6.0 响应式研究界面

- 去掉固定面板的闭合边框、装饰性轨道和绿色身份底块，保留两行左/中/右的信息层级。
- 身份标题改为 `ASTREO / RESEARCH ENGINEERING`，更准确地覆盖天文、计算和系统工程。
- 110 列以下缩短身份与路径，96 列以下隐藏工具链版本，82 列以下隐藏 Git 次级证据。
- `READY` 现在只表示 pane 可以接受输入；上条命令非零退出独立显示为 `EXIT n`，不再误报为设施故障。
- 单 pane 时隐藏编号，只在分屏后显示 `CELL n`；历史浏览仍使用紫色 `ARCHIVE`。
- 运行时工具版本按项目和环境缓存，避免每次 prompt 重复启动 Python、Node、Rust 和 Go。
- 固定模式的输入区收束为低亮度 `INPUT` + 单一状态箭头，命令面板改为动作优先命名。

```text
LUNI  ASTREO / RESEARCH ENGINEERING        LOC ~/Projects/astreo        OBS 18:46
SYS ZSH · PY 3.14.6                    VCS BRANCH main +2 ~1             ● READY

INPUT ❯
```

## 2.5.4 三段观测轨道

- 删除标题与字段中重复出现的 `WORKCELL`；身份标题改为 `ASTREO // ORBITAL RESEARCH`，当前位置缩写为 `LOC`。
- 删除 `RUNTIME` 和固定 17 列空白，环境压缩为自然长度的 `SYS ZSH · PY 3.14.6`。
- 删除全部内部 `│` 分隔线；两行均采用官方支持的 left/centre/right 三段对齐和短水平轨道。
- 第一行是身份 / 空间坐标 / 观测时间，第二行是环境 / VCS 证据 / 通道健康，形成上下对应的观测设备节奏。
- 所有结构标签统一为银灰粗体；冰青用于位置与 shell，蓝色用于 Git，黄色用于工具链，黄绿色只保留 LUNI、INPUT 与 READY。

```text
╭─ LUNI  ASTREO // ORBITAL RESEARCH ──        ── LOC ~/Projects/astreo ──        ── OBS 18:46 ─╮
╰─ SYS ZSH · PY 3.14.6 ──                     ── VCS STANDBY ──                   ── CH 0 · ● READY ─╯
```

## 2.5.3 固定列仪器面板与启动目录保护

- 两行前导舱格统一为 26 列，`WORKCELL` 与 `VCS` 标签统一为 9 列，因此分隔线、标签和数据起点严格垂直对齐。
- 两个结构标签统一使用黄绿色与粗体；路径保留冰青，Git 数据保留蓝色，让结构一致而数据语义仍可一眼区分。
- 运行环境收束为固定 17 列，语言版本移到第三级数据舱；字段过长时使用 `…`，不再推动后续列。
- 安装器在 `.zprofile` 最前方加入独立、可回滚的工作目录保护。如果 Ghostty 继承了已删除或不可读的解压目录，会在 Homebrew/Conda 启动前回到 HOME。
- 状态舱 launcher 也会再次检查目录，避免无效路径传入 tmux。

设计仍遵循角色设定：银灰是研究设施结构，冰青/蓝色是数据与证据通道，黄绿色只用于身份、结构标签、INPUT 与 READY，紫色只进入 rebase/merge 等深层状态；`OBS` 与稀疏轨道线负责天文感，不增加霓虹装饰。

## 2.5.2 输入锁定与响应式舱框修复

- 修复 `client-detached` hook 丢失 session target 后产生的 `kill-session: -t expects an argument`。
- 清理会话时改用 tmux 专门提供的 `hook_session` 上下文，并在执行前检查目标，不再使用可能为空的普通 `session_id`。
- 每个 Ghostty 顶层终端创建唯一工作舱，不再用 `new-session -A` 重连可能停在 `ARCHIVE` 的旧会话。
- 从现有 LUNI 会话内升级时，安装器会立即重新加载状态舱并主动退出 copy mode。
- 长路径限制为 38 列，窄窗口使用短标题，保证 `╭…╮ / ╰…╯` 右侧边角可见。

如果当前画面右上显示 `[0/0]` 且无法输入，先按 `q` 或 `Esc` 退出 `ARCHIVE`。安装 2.5.2 后建议关闭该 Ghostty 标签页并新建一个标签页，让新的隔离工作舱干净启动。

## 2.5.1 闭合状态舱与旧配置诊断

- 两行状态轨道改为 `╭─…─╮` / `╰─…─╯` 四角闭合结构，不增加占用高度。
- WORKCELL、OBS、RUNTIME、VCS、CHANNEL 与健康节点之间增加短工业导轨。
- `READY` 改为黄绿色 `● READY`，错误改为红色 `◆ FAULT n`。
- 多工具链使用 `·` 分隔，新增完整字段字典 `STATUS-FIELDS.md`。
- Shell 安装器会检测仍在使用的 2.4.1 `Export Session Log` 无效面板项，并提示运行同包的 `./install.sh` 更新 Ghostty 层。

如果 Reload Configuration 仍报告 `LUNI // Export Session Log`，说明只升级了 Shell，Ghostty 仍在读取旧的 2.4.1 文件。在当前包目录运行：

```sh
./install.sh
```

再执行一次 Ghostty 的 Reload Configuration 即可；无需卸载或手动删除配置。

## 2.5.0 固定 LUNI 状态舱

Starship 的多行状态面板本质上是 prompt，所以每执行一次命令就会再写入一次滚屏。2.5.0 增加隔离的 tmux 状态层，把角色化界面固定在终端最上方：

```text
╭─ [ LUNI ] ASTREO // RESEARCH WORKCELL │ WORKCELL ~/Projects/astreo ───   ─── OBS 21:07 ─╮
╰─ RUNTIME SYS ZSH ENV research PY 3.13.5 │ VCS BRANCH main +2 ~1 ?1 ─── CHANNEL 0 │ ● READY ─╯
[ INPUT ] ❯ python analysis.py --input prices.parquet
```

- 第一行固定显示身份、workdir 与观测时间；
- 第二行固定显示 Shell、Conda/venv、语言工具链、Git 分支/操作/改动、上一条命令耗时与故障码；
- 下面的 Starship 只保留 `[ INPUT ] ❯`，状态不再随每条命令重复；
- 黄绿、冰青、蓝、紫和黄色均引用 Ghostty 的 ANSI 语义色，因此浅色/深色主题会同步切换；
- 使用专用 `astreo-luni` tmux socket，不读取、不覆盖、也不嵌套用户自己的 tmux 会话。
- Cursor/VS Code、SSH、`zsh -c`、缺少 tmux 或已有其他 tmux 的会话会自动回退到完整 Classic Prompt，不会退化成无目录的裸箭头。

固定模式是可选的，因为 tmux 会接管该会话的滚屏。启用后用鼠标滚轮或 `Ctrl+B` 后按 `[` 进入历史；输入 `luni-log` 可导出完整 pane 历史。普通 Ghostty 模式与原来的完整 Starship 面板都继续保留。

## 2.4.2 命令面板修复

- 移除 Ghostty 1.3.1 会拒绝的自定义命令面板动作 `write_scrollback_file:open`。
- 其余 LUNI 命令面板项统一为 Ghostty 自身规范化输出使用的字段格式：`title:"…",description:"…",action:"…"`。
- “导出完整滚屏”功能保留为平台快捷键：macOS 使用 `Cmd + Shift + E`，Linux 使用 `Ctrl + Shift + E`。
- `self-check.sh` 现在会自动查找 `/Applications/Ghostty.app`，并用 `+validate-config` 通过 `validate-all.ghostty` 一次加载 universal、macOS 与 Linux 使用的全部配置层；不再以可能漏报配置诊断的 `+show-config` 作为解析测试。

Ghostty 官方文档将 `command-palette-entry` 定义为 `title`、可选 `description` 和 `action` 三个字段，动作采用 keybind 语法。`write_scrollback_file:open` 本身仍是有效 keybind；问题只出现在 Ghostty 1.3.1 的自定义命令面板解析路径。

## 2.4.1 兼容性修复

- 修复 macOS 自带 Python 3.9/3.10 没有 `tomllib` 时，`self-check.sh` 被错误判为失败的问题。
- TOML 校验依次使用 Python 3.11+ 的 `tomllib`、已安装的 `tomli`、pip 内置的 `tomli`；三者都不存在时，自动使用零依赖的 Prompt 格式结构读取器。
- 无需运行 `pip install tomli`，也不会修改系统 Python。
- 原生 Starship 检查仍会在 Starship 可用时解析并渲染完整 TOML；兼容读取器仅承担本脚本需要的顶层 `format` 结构检查。

## 2.4 系列的主要设计

### Light — Ceramic Workcell

- 背景为低眩光陶瓷白 `#E8EAE4`，不是纯白。
- 文字和 ANSI 色改为适合浅底的深色工业颜料。
- 黄绿色集中在光标、LUNI 身份块、输入通道、搜索与可执行状态，不铺满界面。

### Dark — Deep Workcell

- 背景为近黑蓝石墨 `#090C11`。
- 与浅色模式保持同一套颜色语义，只改变亮度和对比度。
- macOS 原生界面跟随系统外观；标签式终端标题栏由当前终端背景亮度决定。

### Classic Starship — 可选的滚屏式研究工作单元

```text
╭─ [ LUNI ] ASTREO // RESEARCH WORKCELL ───────────────────── [ 21:07 ]
│ WORKCELL  ~/Projects/hk-state-system
│ RUNTIME   SYS ZSH  ENV research  PY v3.13.5  PKG v0.8.2  ΔT 4.8s
│ VCS       BRANCH main  +2 ~1 ?1  LINES +42 -7
╰──────────────────────────────────────────────────── MANUAL CHANNEL

[ INPUT ] ❯ python analysis.py --input prices.parquet --window 20
```

这是 `--classic-prompt` 使用的兼容布局。工作目录、运行环境、版本控制与输入区被分成独立区域，但它仍会在每条命令后重复；需要固定顶部时使用 2.5.0 的 `--fixed-dashboard`。

动态信息包括：Zsh 层级、SSH 身份、Conda、Python/venv、Node、Rust、Go、包版本、direnv、容器、Git 分支/操作/文件状态/行数变化、命令耗时、后台任务、低电量、高内存与非零退出码。非 Git 目录显示低亮度 `STANDBY`，保持结构稳定。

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
