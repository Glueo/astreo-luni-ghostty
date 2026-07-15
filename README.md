# Astreo / LUNI Ghostty

一套面向 macOS 的 Ghostty 工作终端配置，组合 Ghostty、Starship、Zsh 与隔离的 tmux 状态层。界面使用低眩光浅色、近黑蓝深色和稳定的语义色，将目录、运行环境、Git 证据与命令状态组织成可长期使用的工作舱，而不是高饱和的装饰性科幻面板。

```text
╭─ [ LUNI ] ─◆─ ASTREO // DEEP-SPACE SYSTEMS ─ JD 2461236.365800 · TIME 07-15 · 11:46:08 ─╮
│ INSTRUMENT CONDA research · PY 3.13.5                              OBSERVATION CELL │
│ ◆ EVIDENCE BRANCH main +2 ~1 ?1                              ΔT 4.8s · ● READY │
╰─ LOC ~/Projects/astreo-luni-ghostty/shell ───────────────────── OPERATOR CHANNEL ─╯

[ INPUT ] ❯
```

## 核心能力

- 固定四行状态舱：状态停留在终端顶部，不随每条命令写入滚屏。
- Light / Dark 双主题：浅色为低眩光陶瓷白，深色为近黑蓝石墨，ANSI 颜色在两套主题中保持相同语义。
- 响应式布局：根据 52、82、112、132 列等宽度层级缩短字段，始终保留边框和关键状态。
- Git 证据：显示分支、操作、暂存、修改、未跟踪、删除、重命名、冲突以及 ahead/behind。
- 环境识别：按项目证据显示 Conda、venv、Python、Node、Rust 与 Go，不扫描无关进程树。
- 命令语义着色：命令、选项、字符串、变量、重定向、替换与错误使用不同但克制的颜色。
- 隔离运行：固定状态舱使用专用 `astreo-luni` tmux socket，不读取或修改用户的 `~/.tmux.conf`。
- 作用域明确：LUNI Shell 层只在 Ghostty 和隔离状态舱中启用，Terminal.app、IDE、SSH 与其他 tmux 会话保持原有行为。

## 状态舱怎么读

四行分别承担不同职责：

1. `LUNI / ASTREO / JD / TIME`：身份、UTC 儒略日期与本地时钟；
2. `INSTRUMENT`：当前环境和与项目有关的工具链；
3. `EVIDENCE`：Git 状态、命令耗时、退出证据与输入状态；
4. `LOC / OPERATOR CHANNEL`：当前目录和操作员控制权。

Git 字段使用紧凑证据符号：

| 状态 | 含义 |
|---|---|
| `BRANCH main` | 当前分支 |
| `+n` | 已暂存文件数 |
| `~n` | 未暂存修改数 |
| `?n` | 未跟踪文件数 |
| `-n` | 删除文件数 |
| `»n` | 重命名文件数 |
| `!n` | 冲突文件数 |
| `↑n / ↓n` | 相对 upstream 的 ahead / behind |
| `REBASING / MERGING` | 正在进行的 Git 操作 |
| `STANDBY` | 当前目录不在 Git 仓库内 |

完整字段说明见 [STATUS-FIELDS.md](STATUS-FIELDS.md)，布局与滚屏模型见 [DASHBOARD.md](DASHBOARD.md)。

## Git 状态刷新

状态舱通过两条互补路径更新 Git 证据：

- 当前 shell 每次返回 prompt 时刷新，覆盖本 pane 执行的 Git 和文件操作；
- pane 重新获得终端焦点时刷新，覆盖其他 pane、编辑器或外部进程造成的仓库变化。

焦点刷新只启动一次短生命周期助手，不创建常驻 watcher，也不按秒轮询 Git。tmux 的每秒重绘只负责本地时钟与状态格式。

## 安装

先在项目目录运行完整自检：

```sh
./self-check.sh
```

安装 Ghostty 主题、配置层和命令面板：

```sh
./install.sh
```

安装 Starship、Zsh 语义着色、tmux，并启用固定状态舱：

```sh
./install-shell.sh --fixed-dashboard --install-deps
exec zsh
```

最后检查实际生效状态：

```sh
./diagnose-shell.sh
```

安装器只在最终内容确实变化时创建备份。Ghostty 配置位于 `~/.config/ghostty/astreo-luni/`，不会删除用户自己的 `profiles/`、`assets/` 或 `optional/` 目录。

## 日常操作

### Ghostty

- `Cmd + \``：打开全局设施控制台；
- `Cmd + Shift + P`：打开 Ghostty 命令面板；
- `Cmd + Shift + Enter`：聚焦或恢复当前分屏；
- `Cmd + Shift + Up/Down`：在 Shell Prompt 之间跳转；
- `Cmd + Shift + O`：切换透明与不透明；
- `Cmd + Shift + R`：冻结或恢复当前终端输入；
- `Cmd + Shift + E`：在普通非 tmux 模式导出滚屏。

### 固定状态舱

- 鼠标滚轮或 `Ctrl+B` 后按 `[`：进入历史浏览；
- `q` 或 `Esc`：退出历史浏览；
- `Ctrl+B` 后按 `|`：左右分 pane；
- `Ctrl+B` 后按 `-`：上下分 pane；
- `Ctrl+B` 后按方向键：切换到相邻 pane；
- `Ctrl+B` 后按 `o`：循环切换 pane；
- `Ctrl+B` 后按 `q`：显示 pane 编号，再按编号跳转；
- `Ctrl+B` 后按 `z`：最大化当前 pane，再按一次还原；
- `Ctrl+B` 后按 `Ctrl+方向键`：逐格调整 pane 大小；
- `Ctrl+B` 后按 `Alt+方向键`：每次调整 5 格；
- `Ctrl+B` 后按 `c`：新建窗口；
- `Ctrl+B` 后按 `n` / `p`：切换到下一个/上一个窗口；
- `Ctrl+B` 后按 `r`：重载状态舱配置；
- `exit` 或 `Ctrl+D`：关闭当前 pane；
- `Ctrl+B` 后按 `&`：关闭整个窗口，tmux 会要求确认；
- `luni-log`：导出当前 pane 的完整历史。

这里的 pane 指同一个 LUNI tmux window 内的分区。按键采用 tmux 前缀序列：先按 `Ctrl+B` 并松开，再按第二个键；输入 `|` 通常需要 `Shift+\`。也可以直接运行：

```sh
tmux split-window -h  # 左右分 pane
tmux split-window -v  # 上下分 pane
```

单 pane 显示 `OBSERVATION CELL`；分 pane 后，各区会显示 `CELL 0`、`CELL 1` 等编号。Ghostty 自带的原生 split 会创建彼此独立的顶层终端，每个终端拥有自己的 LUNI session，因此不会增加当前状态舱的 `CELL` 数量。

状态舱已启用 tmux mouse：可以点击 pane 切换焦点、拖动分隔边界调整大小，并用滚轮进入历史浏览。

进入历史浏览后，顶部显示 `ARCHIVE`，第三行显示 `MEMORY TRACE [position/limit]`。时间来自当前历史视图顶行，拖动时日期、时间与 JD 会同步回溯。

## Prompt 模式

固定状态舱适合长期工作，也是推荐模式：

```sh
./install-shell.sh --fixed-dashboard --install-deps
```

Classic Prompt 把完整状态作为普通 Starship prompt 写入滚屏：

```sh
./install-shell.sh --classic-prompt
exec zsh
```

Compact Prompt 保留工作目录、状态线和独立输入区，但减少运行时模块：

```sh
./install-shell.sh --compact-prompt
exec zsh
```

## Conda

固定状态舱将 Conda 环境显示为 `CONDA name · PY version`。为避免 Conda 再在 prompt 前添加 `(base)`，安装器会设置：

```sh
conda config --set changeps1 false
```

这不会关闭环境功能。如果不希望自动激活 base，可自行执行：

```sh
conda config --set auto_activate false
```

## 本机覆盖

安装器会在托管配置之后可选加载：

```text
~/.config/ghostty/astreo-luni.local.ghostty
```

可以在这里覆盖字号、透明度或可选模块，升级时不会被删除：

```ini
font-size = 15
background-opacity = 1
config-file = astreo-luni/optional/astronomy-watermark-dark.ghostty
```

低透明度天文纹理默认关闭，可按当前主题选择：

```ini
config-file = astreo-luni/optional/astronomy-watermark-light.ghostty
```

或：

```ini
config-file = astreo-luni/optional/astronomy-watermark-dark.ghostty
```

## 字体与输入语义

- Ghostty 字符网格：Cascadia Code，启用常见编程连字；
- Ghostty 原生窗口和标签标题：Cascadia Mono；
- Cursor / VS Code 示例：`editor/cursor-vscode-settings.json`。

命令行为冰青，普通参数与路径保持默认前景，选项使用低亮度结构色，字符串为工程绿，变量与算术为黄色，重定向与替换为紫色，错误为红色。

同一个终端字符网格不能按 Prompt 与代码输入动态切换字体，因此 Starship、命令行和终端内编辑器共享 Cascadia Code；原生窗口 UI 使用 Cascadia Mono。

## 资源与生命周期

- prompt 刷新把发生变化的 pane 字段合并为一个 tmux command queue；字段未变化时不启动 tmux client；
- Git 状态使用稳定的 porcelain v2 查询，不解析面向人的彩色输出；
- 焦点刷新助手执行完成即退出，不保留后台 watcher；
- 每个 Ghostty 顶层终端拥有唯一 `workcell-*` session；
- `destroy-unattached on` 在最后一个 client 离开后销毁 workcell；
- `exit-empty on` 在最后一个 session 消失后关闭隔离 server；
- 安装器和 launcher 只清理 detached 的旧 `workcell-*`，不会终止活动 session。

## 验证

`self-check.sh` 覆盖 Shell/Zsh 语法、安装幂等性、三套 Starship Prompt、Git 状态解析、焦点刷新助手、响应式 tmux 渲染、session 生命周期、Ghostty include 图、主题和平台边界。

```sh
./self-check.sh
./diagnose-shell.sh
```

项目文件分工：

- `config*.ghostty` 与 `astreo-luni/`：Ghostty 配置层；
- `themes/`：Light / Dark 主题；
- `prompt/`：三套 Starship Prompt；
- `shell/`：Zsh 语义层、dashboard bridge、焦点刷新与 session 清理；
- `tmux/`：固定状态舱布局；
- `tests/`：安装和 dashboard 回归测试。

版本变更记录集中维护在 [CHANGELOG.md](CHANGELOG.md)，不与本页的使用说明混排。
