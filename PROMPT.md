# LUNI Prompt 与固定状态舱

## 推荐：Fixed Dashboard

```text
╭─ [ LUNI ] ─◆─ ASTREO // DEEP-SPACE SYSTEMS                 OBS 07-14 · 21:07 ─╮
│ ENV research · PY 3.13.5       VCS BRANCH main +2 ~1 ?1          ● READY │
╰─ LOC ~/Projects/hk-state-system/src ────────────────────────╯

[ INPUT ] ❯ python analysis.py --input prices.parquet --window 20
```

顶部三行由 tmux 状态栏绘制，不属于 shell 输出，因此不会在每条命令后复制。`LOC`、环境/工具链与 `VCS` 在每次出现 prompt 前刷新；Codex/Claude 前台进程由 tmux 定时刷新。

状态含义：

| 标记 | 内容 |
|---|---|
| `LOC` | 当前工作目录（空间坐标），HOME 压缩为 `~` |
| `ENV` / `VENV` | 非 base Conda 环境或 Python virtualenv |
| `PY`, `NODE`, `RS`, `GO` | 当前项目检测到的语言工具链版本 |
| `LINK CODEX` / `LINK CLAUDE` | 当前 pane 正运行的智能协作 CLI |
| `BRANCH` / `DETACHED` | Git 分支或 detached commit |
| `REBASING`, `MERGING` 等 | 当前 Git 操作 |
| `+ ~ ? - » !` | staged、modified、untracked、deleted、renamed、conflicted 计数 |
| `↑ ↓` | ahead / behind |
| `ΔT` | 上一条耗时超过 1.2 秒的命令 |
| `EXIT n` | 上一条命令非零退出，不等同于系统故障 |
| `READY` | 当前 pane 可以接受输入 |
| `ARCHIVE // MEMORY TRACE` | 当前 pane 正处于 tmux 历史/复制模式 |

`base` 环境默认不显示；这避免一个永久存在、信息量很低的标签占用顶部空间。命名环境仍显示为 `ENV research`。

启用：

```sh
./install-shell.sh --fixed-dashboard --install-deps
exec zsh
```

完整说明与滚屏差异见 `DASHBOARD.md`。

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
