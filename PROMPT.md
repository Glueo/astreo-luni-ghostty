# LUNI Prompt 与固定状态舱

## 推荐：Fixed Dashboard

```text
╭─ [ LUNI ] ─◆─ ASTREO // DEEP-SPACE SYSTEMS ─ JD 2461236.365800 · TIME 07-15 · 11:46 ─╮
│ INSTRUMENT CONDA research · PY 3.13.5                     OBSERVATION CELL │
│ ◆ EVIDENCE BRANCH main +2 ~1 ?1                       ΔT 4.8s · ● READY │
╰─ LOC ~/Projects/hk-state-system/src ──────────────────── OPERATOR CHANNEL ─╯

[ INPUT ] ❯ python analysis.py --input prices.parquet --window 20
```

顶部四行由 tmux 状态栏绘制，不属于 shell 输出，因此不会在每条命令后复制。`LOC`、环境/工具链与 `VCS` 在每次出现 prompt 前刷新；tmux 定时刷新只负责重绘时钟和现有字段。

状态含义：

| 标记 | 内容 |
|---|---|
| `LOC` | 当前工作目录（空间坐标），HOME 压缩为 `~` |
| `JD` | 132 列以上显示的 UTC 儒略日期，随 tmux 状态刷新实时换算 |
| `INSTRUMENT` | 当前命名环境和项目工具链 |
| `EVIDENCE` | Git 与上一条命令的可复核证据 |
| `CONDA` / `VENV` | Conda 环境（包括 base）或 Python virtualenv；Conda 后优先显示对应 Python |
| `PY`, `NODE`, `RS`, `GO` | 当前项目检测到的语言工具链版本 |
| `BRANCH` / `DETACHED` | Git 分支或 detached commit |
| `REBASING`, `MERGING` 等 | 当前 Git 操作 |
| `+ ~ ? - » !` | staged、modified、untracked、deleted、renamed、conflicted 计数 |
| `↑ ↓` | ahead / behind |
| `ΔT` | 上一条耗时超过 1.2 秒的命令 |
| `EXIT n` | 上一条命令非零退出，不等同于系统故障 |
| `READY` | 当前 pane 可以接受输入 |
| `ARCHIVE/ARCH/ARC [position/limit]` | 当前 pane 正处于 tmux 历史模式；顶轨替代 TIME 显示浏览位置 |
| `OPERATOR CHANNEL` | 命令与最终判断由人类操作员发出，不表示网络连接 |

Conda 环境明确显示为 `CONDA name · PY x.y.z`；窄屏仍优先保留环境名和 Python，只截断较低优先级工具链。

启用：

```sh
./install-shell.sh --fixed-dashboard --install-deps
exec zsh
```

完整说明与滚屏差异见 `DASHBOARD.md`。

Shell 层只在 Ghostty 或 LUNI 自己的隔离 tmux server 内启用；macOS Terminal.app、IDE 与 SSH 保留各自原生 prompt 和输入样式。

## Classic Profile

`prompt/starship.toml` 保留 2.4 系列的五区 Starship 仪表盘，适合不希望使用 tmux 的会话：

```text
╭─ [ LUNI ]  ASTREO // DEEP-SPACE SYSTEMS ──────────────── [ 21:07 ]
│ WORKCELL  ~/Projects/hk-state-system
│ RUNTIME   SYS ZSH  ENV research  PY v3.13.5  PKG v0.8.2  ΔT 4.8s
│ VCS       BRANCH main  +2 ~1 ?1  LINES +42 -7
╰──────────────────────────────────────────────────── MANUAL CHANNEL

[ INPUT ] ❯
```

它的信息更完整，但由于 Starship 是 prompt，每次命令完成都会再次打印整块面板：

```sh
./install-shell.sh --classic-prompt
```

## Compact Profile

`prompt/starship.compact.toml` 减少模块，但仍是滚屏式 prompt：

```sh
./install-shell.sh --compact-prompt
```

## 颜色语义

三种模式只引用 ANSI 颜色，不写死 RGB：

- 绿：LUNI 身份、就绪和行动节点；
- 青：路径、运行时与数据通道；
- 蓝：Git 证据链；
- 黄：变化、工具链、耗时；
- 紫：Git 操作和深层状态；
- 红：命令退出与阻塞性异常；
- bright-black：结构、标签与低优先级注释。

因此 Light 的陶瓷白工业界面与 Dark 的深空石墨界面会保持同一种语义，只改变亮度和对比度。
