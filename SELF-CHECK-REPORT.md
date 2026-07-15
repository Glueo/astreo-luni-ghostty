# Astreo / LUNI Ghostty 2.7.1 自检报告

**执行日期：** 2026-07-15
**执行环境：** macOS、Python 3.9.6、Zsh 5.9、Starship 1.26.0、tmux 3.7b、Ghostty 1.3.1  
**结果：** 9 passed、0 warnings、0 failed。

## 2.7.1 重点验证

- prompt 返回与 pane 重新获得焦点均会刷新 Git 证据；焦点路径覆盖其他 pane、编辑器和外部进程造成的仓库变化。
- 焦点助手只更新 `@luni_vcs_branch`、`@luni_vcs_operation`、`@luni_vcs_state` 与 `@luni_signal` 四个 pane option，执行完成即退出，不保留 watcher。
- 安装器会部署焦点助手、设置运行中 tmux server 的助手路径并重新 source 配置；诊断脚本检查助手可执行性、Zsh 语法与 hook 安装。

- 固定状态舱使用 `status = 4`、`status-position = top` 与四项 `status-format[]`。
- 第一行以 `╭/╮` 闭合，第二、三行以 `│/│` 闭合，第四行以 `╰/╯` 闭合。
- 顶轨、底轨和内容空白使用 tmux `R` 重复格式，并根据 `window_width`、显示宽度和整数运算生成，不使用百分比 `width` 或 align 裁切。
- 在 52、64、72、82、90、112、120、131、132、160 列注入超长环境、Git 分支、Git 操作、文件状态、LOC、耗时和退出码；每一行显示宽度都严格等于窗口宽度。
- 检查 112/82/52 列三档身份、INSTRUMENT、EVIDENCE、LOC 与通道文案。
- 检查 132 列 JD 阈值与 Unix epoch 0 = JD 2440587.500000 基准，确认六位计算不依赖外部进程或本地时区。
- 检查窄档单 pane 使用 `OBS CELL`，分屏后才使用 `CELL n`，并始终保留 `EXIT n` 与 `● READY`。
- 检查响应式标签仅做 `INSTRUMENT→INST`、`EVIDENCE→EVID`、`OPERATOR CHANNEL→OP CH` 的同义缩写；52 列仍保留 TIME、LUNI 状态节点与完整 Python 版本，64 列开始恢复 Git state。
- 检查 Conda（包括 base）呈现为 `CONDA name · PY x.y.z`；过长环境名在窄档中间截断，不牺牲 Python 版本。
- 检查 short LOC 保留 `~/…/` 或 `/…/` 锚点、仓库身份和当前 leaf，不依赖 tmux 从右侧直接截断。
- 原生写入相隔两秒、带 tmux 行时间的两批 scrollback 后进入 copy mode，确认三档顶轨的 `HH:MM:SS` 精确等于各自 `top_line_time`，而不是当前时钟；132 列以上由同一历史 epoch 同时产生 JD、日期与时间。普通 TIME 同样在所有宽度保留秒；第三行以 `MEMORY TRACE [position/limit]` 显示历史位置，pane 内原生重复提示为空。
- 浅色主题正文对比保持高于 7:1，光标、选区与两类搜索表面对比保持高于 4.5:1，同时限制陶瓷背景峰值亮度并降低 ANSI 亮色饱和度。
- 验证 LUNI Shell 只在 Ghostty/LUNI tmux 中启用；Apple Terminal 环境不设置 LUNI Starship 或语法高亮。
- 确认 tmux 配置不包含 Codex/Claude 或 `pane_current_command` 等工具专属逻辑。
- 使用 `destroy-unattached on` 与 `exit-empty on` 管理 session，并显式清除旧 `client-detached` hook。
- 独立验证 `luni-session-cleanup.sh` 只删除 detached 的 `workcell-*`，保留非 LUNI 测试 session。
- 验证新 detached session 会由 tmux 原生策略自动销毁，无需手写 kill hook。
- launcher 包含显式 `start-server → source-file → new-session` 命令队列，已有 server 也会读取最新配置。
- Shell 安装器会复制可执行 cleanup helper，并从 LUNI 外部刷新运行中的隔离 server。
- 连续重载 tmux 配置十次，`terminal-features` 始终只有默认三项与一个完整 Ghostty feature entry，不再发生 server array 增长。
- dashboard 行为回归验证 17 个字段单次批量提交、无变化时零 tmux client、变化时一次 batch + 一次 refresh、失败后的完整重同步，以及分号/换行/格式字符/Unicode 值安全。
- Git 原生仓库回归覆盖 mixed state、detached、unborn、linked worktree、ahead/behind、merge conflict、rebase/cherry-pick/revert/bisect，并保持仓库内每次 prompt 恰好两个 Git 命令。
- 隔离 HOME 中验证 Shell/Ghostty 安装器：相同内容连续安装不增加备份，真实用户改动仍生成备份且被保留。

## 性能与资源审计

以下数据来自同一台 macOS 测试机上的隔离仓库和隔离 tmux socket，用于发现回归与持续增长，不作为跨机器性能承诺：

- 250 次无变化 prompt 刷新总计 4.851 秒，平均 19.402 ms；状态未变化时不会启动 tmux client。
- 250 次焦点刷新总计 5.83 秒，平均约 23.3 ms；刷新由事件触发，不进入每秒状态重绘路径。
- tmux server RSS 在三批各 250 次焦点刷新中为 `3344 → 3632 → 3632 → 3632 KB`：首批建立内部结构后形成平台，后续 500 次没有继续增长。
- 重复刷新后 LUNI pane option 数固定为 4，残留 `luni-dashboard-refresh.zsh` 进程数为 0。
- 连续 10 次创建、附着并断开隔离 workcell，session/server 回收失败数为 0。

## 自动结果

```text
PASS  POSIX shell syntax for package scripts
PASS  Prompt structure, include graph, themes, assets, separation, and Zsh style keys
PASS  Shell and Ghostty installers avoid no-op backup growth
PASS  Zsh native syntax parse for syntax and fixed-dashboard layers
PASS  Dashboard state, Git, runtime, LOC, batching, and hook regression
PASS  Zsh syntax-highlighting profile loads interactively
PASS  Starship native render for all three prompt profiles
PASS  tmux native render for responsive four-row chamber and session lifecycle
PASS  Ghostty native validation for universal, macOS, and Linux configs

Summary: 9 passed, 0 warnings, 0 failed.
```

## 额外隔离验证

- `install-shell.sh --fixed-dashboard` 在临时 HOME 中连续运行两次，`.zshrc` 与 `.zprofile` 均只保留一组托管标记。
- cleanup helper 安装后保持可执行，安装副本与包内文件 SHA-256 一致。
- launcher 通过真实 PTY 创建并附着唯一 workcell；client detach 后该 session 立即销毁，其他验证 session 不受影响。
- Ghostty 命令面板的角色化标题仍通过 Ghostty 1.3.1 原生组合配置验证。

## 应用顺序

```sh
./install.sh
./install-shell.sh --fixed-dashboard --install-deps
exec zsh
./diagnose-shell.sh
```

安装器会刷新已经运行的 LUNI server，并清理 detached 的旧 `workcell-*`。活动 session 不会被删除；关闭其最后一个 Ghostty client 后，由 tmux 原生销毁。
