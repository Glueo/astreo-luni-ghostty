# Fixed Dashboard 使用说明

## 为什么需要 tmux

Starship 只能生成 shell prompt；prompt 必须随命令重新出现，无法固定在屏幕顶部。tmux 提供真正独立于 pane 内容的多行状态栏，因此可以让 LUNI 状态舱始终固定，同时保留颜色、层级、条件字段与当前 pane 状态。

```text
╭─ LUNI  ASTREO // ORBITAL RESEARCH ──  ── LOC ~/Projects/hk-state-system ──  ── OBS 21:07 ─╮
╰─ SYS ZSH · PY 3.13.5 ──               ── VCS BRANCH main +2 ~1 ?1 ──        ── CH 0 · ● READY ─╯

[ INPUT ] ❯ python analysis.py --input prices.parquet --window 20
```

2.5.4 不再把状态舱当成固定列表格。两行分别使用左/中/右三段对齐，短水平轨道提供天文仪器感，内部不再出现竖直舱壁。LOC 路径在 44 列收束，runtime 按内容自然伸展。详细字段和值见 `STATUS-FIELDS.md`。

如果右上角出现 `[0/0]`，当前 pane 正在 `ARCHIVE`/copy mode，按 `q` 或 `Esc` 返回输入。2.5.2 不会再把新终端重连到遗留在该模式的旧会话。

本配置使用：

- `status-position top`：固定在顶部；
- `status 2` 与两项 `status-format[]`：两行仪表盘；
- pane 级 `@luni_*` 字段：每个 pane 保有自己的 workdir/runtime/VCS；
- ANSI 10/14/12/13/11/9：自动适配 Ghostty Light/Dark 主题；
- `tmux -L astreo-luni`：使用独立 socket，不加载或污染用户自己的 tmux server。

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

固定模式只在顶层 Ghostty 交互 shell 自动启动。SSH、`zsh -c`、IDE 终端以及已经位于其他 tmux server 内的 shell 不会被嵌套接管，并自动回退到完整 Classic Starship，避免只剩 INPUT 而看不到目录。

## Miniconda

Conda 自己的 `changeps1` 会在 prompt 前添加 `(base)`。固定状态舱不需要这个重复前缀：

```sh
conda config --set changeps1 false
exec zsh
```

命名环境会在顶部显示，例如 `ENV research`。`base` 仍可保持激活但默认隐藏。如果也不想自动激活 base：

```sh
conda config --set auto_activate false
exec zsh
```

## 滚屏与导出

固定模式中，tmux 管理 pane 历史。这是实现真正固定顶部状态栏的必要代价：

- 鼠标滚轮：进入并浏览 tmux 历史；
- `Ctrl+B` 后按 `[`：进入 `ARCHIVE`/copy mode；
- `q`：离开 copy mode；
- `luni-log`：导出当前 pane 的完整历史，并在 macOS 文本编辑器中打开。

Ghostty 的 `Cmd + Shift + E` 仍适用于普通模式；固定模式应使用 `luni-log`，因为 Ghostty 外层滚屏不等同于 tmux pane 历史。

## tmux 内部操作

- `Ctrl+B` 后按 `|`：左右分 pane；
- `Ctrl+B` 后按 `-`：上下分 pane；
- `Ctrl+B` 后按 `c`：新建窗口；
- `Ctrl+B` 后按 `r`：重载 LUNI dashboard；
- `Ctrl+B` 后按 `[`：浏览历史。

Ghostty 自身的 Split 仍可继续使用；每个 Ghostty Split 会拥有独立的顶部状态舱。
