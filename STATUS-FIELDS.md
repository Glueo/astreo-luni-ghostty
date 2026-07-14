# LUNI 状态舱字段字典

## 第一轨：身份与空间

| 字段 | 当前截图 | 可能的值与状态 |
|---|---|---|
| `LUNI` | `LUNI` | 状态舱身份节点，固定显示；黄绿色代表可操作/在线。 |
| `ASTREO // ORBITAL RESEARCH` | 固定标题 | 角色化轨道研究节点名称，不代表系统状态。 |
| `LOC` | `~/downloads` | 当前活动 pane 的空间坐标（工作目录）；HOME 压缩为 `~`，目录变化后在下一个 prompt 前刷新。 |
| `OBS` | `18:01` | Observation clock，24 小时制本地时间，每两秒刷新。 |

Ghostty 标题栏中的 `LUNI // ~/downloads` 是同一 LOC 的窗口级摘要。

## 第二轨：运行环境

2.5.4 将环境收束为左侧自然长度轨道：`SYS ZSH · PY 3.14.6`。Shell/SSH/环境名与语言工具链用中点分组，不再使用固定留白或竖线。

| 字段 | 含义 | 可能的值 |
|---|---|---|
| `SYS` | 运行环境分区标题 | 固定显示。 |
| `ZSH` | 本地 Zsh 通道 | 正常本地 shell；SSH 时变为 `ZSH · SSH host`。 |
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
| `CH 0` | 当前 tmux pane 编号 | 第一个 pane 为 0；分屏后可为 1、2…… |
| `ARCHIVE` | 当前进入 tmux copy/history mode | 按 `q` 或 `Esc` 退出，随后恢复 `CH n` 并可继续输入。 |
| `ΔT 4.8s` | 上一条命令耗时 | 仅达到 1.2 秒时显示，短命令保持安静。 |
| `● READY` | 上一条命令退出码为 0 | 黄绿色行动节点。 |
| `◆ FAULT n` | 上一条命令非零退出 | 红色故障节点，n 是退出码，例如 `FAULT 127` 通常表示命令不存在。 |

## 输入通道

| 字段 | 含义 |
|---|---|
| `INPUT ❯` | 可以输入新命令；成功状态箭头为绿，上一条失败时为红。 |
| `CONT ❯` | 多行命令尚未结束，例如引号、括号或管道仍在继续。 |

## 颜色语义

- 黄绿：身份、可操作、READY；
- 冰青：目录、Shell、运行时数据；
- 蓝：VCS 分支与证据链；
- 黄：工具链、改动、耗时；
- 紫：rebase/merge 等深层操作；
- 红：FAULT 与冲突；
- 灰：边框、轨道、标签和低优先级结构。

所有颜色都引用 Ghostty 的 ANSI palette，因此浅色与深色模式保持含义一致，只改变亮度。
