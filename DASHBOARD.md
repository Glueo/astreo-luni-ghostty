# Fixed Dashboard 使用说明

## 为什么需要 tmux

Starship 只能生成 shell prompt；prompt 必须随命令重新出现，无法固定在屏幕顶部。tmux 提供真正独立于 pane 内容的多行状态栏，因此可以让 LUNI 状态舱始终固定，同时保留颜色、层级、条件字段与当前 pane 状态。

```text
╭─ [ LUNI ] ─◆─ ASTREO // DEEP-SPACE SYSTEMS                 OBS 07-14 · 21:07 ─╮
│ ENV research · PY 3.13.5       VCS BRANCH main +2 ~1 ?1          ● READY │
╰─ LOC ~/Projects/hk-state-system/src ────────────────────────╯

[ INPUT ] ❯ python analysis.py --input prices.parquet --window 20
```

2.6.1 使用三行闭合边框把固定状态与滚动历史隔开。第一行是身份与观测时间，第二行是当前环境/智能协作、VCS 与交互状态，第三行由 LOC 独占并完成底部分界。

三行分别使用 72/28、34/40/26 与 88/12 宽度分区。LOC 由 bridge 预计算 full/medium/short 三种表示：宽屏显示完整路径，中等宽度压缩 Home 与仓库之间的父路径，窄屏保留仓库名与当前叶子目录。

如果右上角出现 `[0/0]`，当前 pane 正在 `ARCHIVE`/copy mode，按 `q` 或 `Esc` 返回输入。2.5.2 不会再把新终端重连到遗留在该模式的旧会话。

本配置使用：

- `status-position top`：固定在顶部；
- `status 3` 与三项 `status-format[]`：三行闭合观测舱；
- pane 级 `@luni_*` 字段：每个 pane 保有自己的 workdir/runtime/VCS；
- `client_width` 与 `width=%`：窄窗口主动切换路径形态，各信息区不会相互覆盖；
- ANSI 10/14/12/13/11/9：自动适配 Ghostty Light/Dark 主题；
- `tmux -L astreo-luni`：使用独立 socket，不加载或污染用户自己的 tmux server。

## Codex 与 Claude CLI

tmux 每两秒读取当前 pane 的前台进程，不需要修改 Codex 或 Claude：

- `codex`：左区显示冰青色 `LINK CODEX // INTELLIGENCE`，右区显示 `◈ CODEX LINK`；
- `claude`：左区显示紫色 `LINK CLAUDE // INTELLIGENCE`，右区显示 `◇ CLAUDE LINK`；
- 退出 CLI 回到 shell prompt 后，自动恢复环境/工具链与 `● READY`。

这里只表示前台协作通道已连接，不推测模型是否正在思考或任务进度。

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

命名环境会在第二行左区显示，例如 `ENV research`。`base` 仍可保持激活但默认隐藏。如果也不想自动激活 base：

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
