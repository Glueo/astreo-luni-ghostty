# Fixed Dashboard 使用说明

## 四行闭合观测舱

Starship 只能生成 shell prompt，无法把状态固定在屏幕顶部。LUNI 使用独立 tmux 状态层，把观测信息与滚动历史彻底分开：

```text
╭─ [ LUNI ] ─◆─ ASTREO // DEEP-SPACE SYSTEMS ─ JD 2461236.365800 · TIME 07-15 · 11:46:08 ─╮
│ INSTRUMENT CONDA research · PY 3.13.5                    OBSERVATION CELL │
│ ◆ EVIDENCE BRANCH main +2 ~1 ?1                    ΔT 4.8s · ● READY │
╰─ LOC ~/Projects/hk-state-system/src ────────────────── OPERATOR CHANNEL ─╯

[ INPUT ] ❯ python analysis.py --input prices.parquet --window 20
```

四行分别承担：

1. `LUNI / ASTREO / JD / TIME`：身份、设施角色、UTC 儒略日期和本地时钟；
2. `INSTRUMENT`：当前命名环境与有项目证据的工具链；
3. `EVIDENCE`：Git、命令耗时、退出证据与输入状态；
4. `LOC / OPERATOR CHANNEL`：空间坐标、操作员控制权与完整底边。

外框不是依靠终端裁切形成。每一行都由左右固定片段和按实际 `window_width` 计算的重复 cell 组成，因此四角、左右边框和底轨始终拥有固定位置。

## 响应式层级

状态舱按列宽主动降低信息密度：

- 132 列及以上：在完整 ASTREO 与本地 TIME 时钟之外增加实时 UTC 儒略日期；
- 112–131 列：完整 ASTREO 标题、日期时间、较长环境/工具链、完整证据和 full LOC；
- 82–111 列：缩短数据长度，结构标签仍使用完整 `INSTRUMENT / EVIDENCE`，底轨只把 `OPERATOR CHANNEL` 同义缩为 `OPERATOR CH`；
- 52–81 列：标签同义缩为 `INST / EVID / OP CH`；LUNI 后仍保留状态节点，并优先保留 Conda+Python、Git operation/state、单 pane `OBS CELL`、完整 `EXIT n · ● READY` 和带坐标锚点的 short LOC；
- 52 列以下仍会保持边框语法，但属于极端窗口，不保证所有字段具有决策价值。

自检会在 52、64、72、82、90、112、120、131、132、160 列注入超长环境、分支和路径，逐行检查 cell 宽度、JD 阈值与闭合字符。

## 人设映射

- 冷白/银灰：设施外层、标签和结构；
- 近黑蓝：深空工作表面；
- 黄绿色：LUNI 身份、已确认、READY 与行动节点；
- 冰青：LOC、环境与运行时数据；
- 蓝色：VCS 证据；
- 黄色：变化、耗时和需要留意的状态；
- 紫色：rebase/merge 与 ARCHIVE 深层状态；
- 红色：冲突和非零退出证据。

`ASTREO` 是操作员身份，`LUNI` 是她进入系统后的工作呼号。界面采用“观测—证据—复核—行动”的工程语言，不依赖任何特定 AI CLI 或外部进程。

## Session 生命周期

固定状态舱使用 `tmux -L astreo-luni` 独立 socket，不读取或污染用户自己的 tmux server。

- 每个 Ghostty 顶层终端创建唯一 `workcell-*` session；
- launcher 每次启动都会显式 `source-file`，已有 server 也会加载最新配置；
- `destroy-unattached on` 在最后一个 client 离开后原生销毁该 workcell；
- `exit-empty on` 在最后一个 session 消失后关闭隔离 server；
- 安装器与 launcher 会安全清理旧版本遗留的、attached=0 的 `workcell-*`，不会删除活动 session。

这取代了旧版依赖 `client-detached` hook 手动 `kill-session` 的方案。

## 安装与切换

```sh
./install-shell.sh --fixed-dashboard --install-deps
exec zsh
./diagnose-shell.sh
```

回到不使用 tmux 的完整 Starship：

```sh
./install-shell.sh --classic-prompt
exec zsh
```

固定模式只在顶层 Ghostty 交互 shell 自动启动。Terminal.app、SSH、`zsh -c` 与 IDE 终端不加载 LUNI 的 Starship 或语法皮肤；已经位于其他 tmux server 内时不会嵌套固定状态舱。

## 滚屏与导出

- 鼠标滚轮：浏览 tmux 历史；
- `Ctrl+B` 后按 `[`：进入 ARCHIVE；三档顶轨都用粉色 `ARCHIVE/ARCH/ARC HH:MM:SS` 替代 TIME，时间取自当前历史视图顶行；132 列以上扩展为粉色 `ARCHIVE`，深色 `JD/TIME` 标签与分隔符，以及粉色 JD、日期、时间数值，三组数值随回溯位置一起变化；第三行用 `MEMORY TRACE/TRACE [position/limit]` 显示历史位置；
- tmux 原生绘制在 pane 内容区、位于 `CHANNEL` 下方的旧位置提示已关闭，避免同一份历史位置出现两次；
- `q` 或 `Esc`：返回输入；
- `luni-log`：导出当前 pane 的完整历史。

Ghostty 的 `Cmd/Ctrl + Shift + E` 继续用于普通非 tmux 模式。

## tmux 内部操作

- `Ctrl+B` 后按 `|`：左右分 pane；
- `Ctrl+B` 后按 `-`：上下分 pane；
- `Ctrl+B` 后按 `c`：新建窗口；
- `Ctrl+B` 后按 `r`：重载当前 LUNI dashboard；
- `Ctrl+B` 后按 `[`：浏览历史。

这些操作针对 LUNI 隔离 tmux window 内的 pane。先按下并松开 `Ctrl+B`，再按第二个键；`|` 通常由 `Shift+\` 输入。也可直接执行 `tmux split-window -h` 或 `tmux split-window -v`。Ghostty 原生 split 会创建独立的顶层终端和 LUNI session，不会增加当前 window 的 `window_panes`，因此不会触发 `CELL n`。

项目、Git 和命令数据会在 shell 返回 prompt 时更新；当 pane 重新获得终端焦点时，一个轻量助手会额外重算该 pane 的 Git 字段，以捕获其他 pane、编辑器或外部进程造成的仓库变化。该机制由焦点事件触发，不持续轮询 Git。tmux 每秒重绘本地时钟，并用内建浮点格式换算六位 JD，不启动语言工具、外部日期命令或进程树扫描。

每次 prompt 最多执行两个 Git 查询，并把所有变化的 pane 字段合并为一个 tmux command queue；若 17 个字段都未变化，则不会启动 tmux client，也不会 refresh。正常变化只使用一次批量写入和一次 refresh；写入失败会使本地缓存失效并重试，避免状态舱与真实 pane 脱节。

tmux 会在终端行进入 scrollback 时为其保存秒级 Unix 时间。ARCHIVE 使用 copy mode 的 `top_line_time` 读取当前历史视图顶行的时间；日期和时钟从 tmux 已经生成的历史 ctime 字符串中提取，JD 由同一历史 epoch 在 tmux 内建算术中换算，因此拖动历史时三者会同步回溯。这里刻意不在 ARCHIVE 中使用 `%H/%M/%S`，避免 status-format 的外层 strftime 把它重新解释成当前时钟。刚进入 copy mode、尚未滚入历史区且 `top_line_time=0` 时只显示 ARCHIVE 标签。
