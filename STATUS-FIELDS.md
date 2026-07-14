# LUNI 状态舱字段字典

## 第一行：身份与观测时间

| 字段 | 含义 |
|---|---|
| `[ LUNI ]` | 星澈进入设施系统后的工作呼号；黄绿色身份块固定保留。 |
| `ASTREO // DEEP-SPACE SYSTEMS` | 宽屏操作员/设施标题；中屏缩为 `ASTREO`，窄屏隐藏。 |
| `● / ◆ / ◇` | 当前证据信号：绿色 clean/standby，黄色有改动，紫色有 Git 深层操作，红色有冲突。 |
| `JD 2461236.365800` | 132 列以上显示的 UTC 儒略日期；由 Unix epoch 在 tmux 内建格式中换算，每秒刷新，不启动外部进程。 |
| `TIME` | 当前时钟；112 列以上显示月日和 `HH:MM:SS`，较窄屏显示 `HH:MM:SS`，避免与 `OBS CELL` 混淆。 |

第一行同时是完整顶边。身份、时间缩短时，空出的 cell 会自动转化为连续轨道线。

## 第二行：INSTRUMENT

这一行只显示当前目录真正相关的环境和工具链，不罗列全局安装的软件。

| 字段 | 可能的值 |
|---|---|
| `LOCAL INSTRUMENT` | 没有命名环境或项目工具链时的低噪声回退；窄屏标签缩为同义的 `INST`。 |
| `CONDA name · PY x.y.z` | 当前 Conda 环境及其 Python；包括 `base`，窄屏仍优先保留这两项。 |
| `VENV name` | Python virtualenv。 |
| `ENVRC LOADED` | direnv 环境已加载。 |
| `PY x.y.z` | Python 项目或环境中的解释器版本。 |
| `NODE x.y.z` | `package.json` 项目中的 Node.js。 |
| `RS x.y.z` | `Cargo.toml` 项目中的 Rust。 |
| `GO x.y.z` | `go.mod` 项目中的 Go。 |
| `OBSERVATION CELL` | 112 列以上的单 pane 工作舱；112 列以下缩为 `OBS CELL`。 |
| `CELL n` | 仅在分屏后显示当前 tmux pane 编号，用于区分同一窗口里的操作单元；单 pane 的 `0` 没有决策价值，因此隐藏。 |

多个环境/工具链字段以冰青色 `·` 分隔。检测结果按项目根、环境和可执行文件路径缓存。

## 第三行：EVIDENCE

### 版本控制

| 状态 | 含义 |
|---|---|
| `STANDBY` | 当前目录不在 Git 仓库内；所在行始终属于 `EVIDENCE`，窄屏只缩为同义的 `EVID`。 |
| `BRANCH main` | 当前 Git 分支。 |
| `DETACHED abc12345` | Detached HEAD。 |
| `REBASING` / `MERGING` | 正在进行的 Git 深层操作。 |
| `CHERRY-PICK` / `REVERTING` / `BISECTING` | 其他显式 Git 操作。 |
| `+n` | staged 文件数。 |
| `~n` | 未暂存修改数。 |
| `?n` | untracked 文件数。 |
| `-n` | 删除数。 |
| `»n` | 重命名数。 |
| `!n` | 冲突数。 |
| `↑n / ↓n` | 相对 upstream 的 ahead / behind。 |

### 交互状态

| 字段 | 含义 |
|---|---|
| `ΔT 4.8s` | 上一条命令耗时达到 1.2 秒后显示。 |
| `REVIEW EXIT n` | 宽屏的非零退出证据，提醒复核但不宣称设施故障。 |
| `EXIT n` | 中屏退出证据。 |
| `EXIT n · ● READY` | 82 列以下始终保留上一条命令状态码与可输入状态，不再压缩成孤立绿点。 |
| `● READY` | 当前 shell 可以接受输入，可与上一条命令的退出证据同时存在。 |
| `ARCHIVE 12:34:56` | 当前 pane 正在浏览 tmux 历史；中屏缩为 `ARCH`，窄屏缩为 `ARC`，三档均保留秒数并统一使用粉色。时间来自 copy mode 的 `top_line_time`，即当前历史视图顶行进入 scrollback 时的时间，会随拖动位置变化。 |
| `ARCHIVE · JD 2461236.365800 · TIME 07-15 · 12:34:56` | 132 列以上的 ARCHIVE 天文时间扩展；ARCHIVE 与三组数值为粉色，JD/TIME 标签和字段间分隔符使用自适应深色前景。宽屏保留秒数，让同一分钟内的历史移动也可见；JD、日期与时间都由同一个历史行 epoch 产生。若尚未滚入历史区且时间为 0，只显示 ARCHIVE 标签。 |
| `MEMORY TRACE [120/4096]` | 历史证据轨及当前/总历史位置，数字使用 tmux 的 copy position/limit；中窄屏同义缩为 `TRACE [120/4096]`。tmux 原生的 pane 内位置提示已关闭，避免在 `CHANNEL` 下方重复显示。 |

## 第四行：LOC 与输入通道

| 宽度 | 路径形态 | 例子 |
|---|---|---|
| 112 列及以上 | full，最多 60 cell | `~/Projects/astreo-luni-ghostty/shell` |
| 82–111 列 | medium，最多 38 cell | `~/…/astreo-luni-ghostty/shell` |
| 52–81 列 | short，最多 32 cell | `~/…/astreo-luni-ghostty/…/shell` |

`OPERATOR CHANNEL` 在中屏缩为 `OPERATOR CH`、窄屏缩为 `OP CH`。它不是网络通道，而是“当前命令控制权属于人类操作员”的设施语义。第四行是独立底轨，不再让 LOC 充当一段可能被裁掉的装饰线。

## Shell 输入提示

| 字段 | 含义 |
|---|---|
| `[ INPUT ] ❯` | 可以输入新命令。 |
| `CONT ❯` | 多行命令尚未结束。 |

## 颜色语义

- 黄绿：身份、确认、READY 和行动节点；
- 冰青：路径、环境和运行时数据；
- 蓝：VCS 分支与证据链；
- 黄：变化和耗时；
- 紫：rebase/merge 与 ARCHIVE；
- 红：命令退出证据与冲突；
- 灰：标签、外框与低优先级结构。

所有颜色均引用 Ghostty 的 ANSI palette，因此 Light 与 Dark 保持同一含义，只改变亮度与对比度。
