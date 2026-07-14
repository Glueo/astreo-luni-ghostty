# LUNI 状态舱字段字典

## 第一轨：身份与观测

| 字段 | 当前截图 | 可能的值与状态 |
|---|---|---|
| `LUNI` | `LUNI` | 状态舱身份节点，固定显示；黄绿色代表可操作/在线。 |
| `ASTREO // DEEP-SPACE SYSTEMS` | 宽屏标题 | 同时覆盖深空观测、计算系统与工程实践；112 列以下缩为 `ASTREO`，86 列以下隐藏。 |
| `●/◆/◇/◈` | 身份后的轨道节点 | 绿色为 clean/standby，黄色为 Git 变化，紫色为深层操作或 Claude，红色为冲突，冰青色为 Codex。 |
| `OBS` | `07-14 · 18:01` | Observation clock，128 列以上显示月日和本地时间；较窄时只显示时间。 |

Ghostty 标题栏中的 `LUNI // ~/downloads` 是同一 LOC 的窗口级摘要。

## 第二轨：工具与智能协作

2.6.1 不再常驻显示用户不需要决策的 `SYS ZSH`。左区按优先级显示当前智能协作 CLI、命名环境、项目工具链，都不存在时才显示低亮度 `LOCAL WORKCELL`。

| 字段 | 含义 | 可能的值 |
|---|---|---|
| `LINK CODEX // INTELLIGENCE` | Codex CLI 是当前前台进程 | 冰青色智能协作通道；右区同时显示 `◈ CODEX LINK`。 |
| `LINK CLAUDE // INTELLIGENCE` | Claude CLI 是当前前台进程 | 紫色智能协作通道；右区同时显示 `◇ CLAUDE LINK`。 |
| `LOCAL WORKCELL` | 没有命名环境或项目工具链 | 低亮度回退，避免为显示而显示无关的 shell 名称。 |
| `ENV name` | 命名 Conda 环境 | 例如 `ENV research`；长期常驻的 `base` 默认隐藏。 |
| `VENV name` | Python virtualenv | 例如 `VENV .venv`；在没有命名 Conda 环境时显示。 |
| `ENVRC LOADED` | direnv | 检测到已加载的 direnv 环境。 |
| `PY x.y.z` | Python 解释器 | Conda/venv 已激活，或项目根存在 `pyproject.toml`、`requirements.txt`、`setup.py`、`.python-version` 时显示。截图中的 `PY 3.14.6` 表示当前 base 中的 Python。 |
| `NODE x.y.z` | Node.js | 项目根存在 `package.json` 且 `node` 可用。 |
| `RS x.y.z` | Rust | 项目根存在 `Cargo.toml` 且 `rustc` 可用。 |
| `GO x.y.z` | Go | 项目根存在 `go.mod` 且 `go` 可用。 |

多个工具链以低亮度 `·` 分隔，只在有证据时出现，不把全局安装的软件全部堆上去。

## 第二轨：版本控制

| 状态 | 含义 |
|---|---|
| `VCS STANDBY` | 当前目录不在 Git 仓库内。 |
| `BRANCH main` | 当前 Git 分支。 |
| `DETACHED abc12345` | Detached HEAD，显示 8 位 commit。 |
| `REBASING` | 正在 rebase。 |
| `MERGING` | 正在 merge。 |
| `CHERRY-PICK` | 正在 cherry-pick。 |
| `REVERTING` | 正在 revert。 |
| `BISECTING` | 正在 bisect。 |
| `+n` | n 个 staged 文件。 |
| `~n` | n 个未暂存修改。 |
| `?n` | n 个 untracked 文件。 |
| `-n` | n 个删除。 |
| `»n` | n 个重命名。 |
| `!n` | n 个冲突。 |
| `↑n` | 本地领先 upstream n 个提交。 |
| `↓n` | 本地落后 upstream n 个提交。 |

干净仓库只显示分支，不显示多余的零计数。

## 右侧通道与健康状态

| 字段 | 含义 | 可能的值 |
|---|---|---|
| `CELL 1` | 当前 tmux pane 编号 | 只在当前窗口存在多个 pane 时显示；单 pane 不显示无用的 `0`。 |
| `ARCHIVE // MEMORY TRACE` | 当前进入 tmux copy/history mode | 宽屏显示完整名称；按 `q` 或 `Esc` 退出，随后恢复可输入状态。 |
| `ΔT 4.8s` | 上一条命令耗时 | 仅达到 1.2 秒时显示，短命令保持安静。 |
| `EXIT n` | 上一条命令非零退出 | 红色证据，例如 `EXIT 127` 通常表示命令不存在；不等同于系统故障。 |
| `● READY` | 当前 pane 可接受输入 | 与 `EXIT n` 可同时出现；72 列以下缩为单个状态点。 |

`ARCHIVE`、Codex 和 Claude 都会替代 `READY`，因为这些状态下 shell 并没有在 prompt 处等待新命令。CLI 检测只根据 tmux `pane_current_command`，不推测模型内部进度。

## 第三轨：LOC 空间坐标

| 宽度 | 路径形态 | 例子 |
|---|---|---|
| 120 列及以上 | full，最多 72 列 | `~/Projects/astreo-luni-ghostty/shell` |
| 90–119 列 | medium，压缩仓库前的父路径 | `~/…/astreo-luni-ghostty/shell` |
| 90 列以下 | short，保留仓库与当前叶子 | `astreo-luni-ghostty/…/shell` |

LOC 所在行同时是状态舱底边框，用来将固定信息与下方滚动历史分开。

## 输入通道

| 字段 | 含义 |
|---|---|
| `[ INPUT ] ❯` | 可以输入新命令；方括号与标签使用低亮度结构色，箭头为实际命令状态色。 |
| `CONT ❯` | 多行命令尚未结束，例如引号、括号或管道仍在继续。 |

## 颜色语义

- 黄绿：身份、可操作、READY；
- 冰青：目录、Codex 协作通道与运行时数据；
- 蓝：VCS 分支与证据链；
- 黄：工具链、改动、耗时；
- 紫：rebase/merge、ARCHIVE 和 Claude 协作通道；
- 红：命令退出证据与冲突；
- 灰：标签和低优先级结构。

所有颜色都引用 Ghostty 的 ANSI palette，因此浅色与深色模式保持含义一致，只改变亮度。
