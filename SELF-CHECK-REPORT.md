# Astreo / LUNI Ghostty 2.5.4 自检报告

**执行日期：** 2026-07-14  
**执行环境：** macOS、Python 3.9.6、Zsh 5.9、Starship 1.26.0、tmux 3.7b、Ghostty 1.3.1  
**结果：** 6 passed、1 warning、0 failed。

## 本次新增检查

- 状态舱保持 `status = 2`、`status-position = top`，并同时存在 `╭─/─╮/╰─/─╯` 四角。
- READY/FAULT 分别存在 `● READY` 与 `◆ FAULT n` 节点。
- Zsh runtime 工具链以 `·` 分隔，dashboard bridge 继续通过 Zsh 5.9 原生解析。
- 新增 `STATUS-FIELDS.md`，覆盖截图中全部字段和值。
- Shell 安装器包含旧 2.4.1 `Export Session Log` 检测，不会把“只升级了 Shell”误判成 Ghostty 已升级。
- 包内 Ghostty workflow 不包含无效 Export 面板项；完整滚屏导出仍由平台 keybind 保留。
- detached hook 改用专用 `#{hook_session}` 并带空值防护，不再使用普通 `#{session_id}`。
- launcher 不再使用 `new-session -A`，并为每个顶层 Ghostty 会话创建唯一 session。
- LOC 使用 tmux 原生格式修饰符在 44 列收束，避免长路径侵入观测时间。
- 从活动 LUNI 会话升级时，安装器会重新加载配置并取消 copy mode。
- dashboard 使用 identity/LOC/OBS 与 SYS/VCS/health 两条三段观测轨道。
- 状态格式包含官方 `align=centre/right`，且不含内部 `│`、字符型 fill 或 status-format `absolute-centre`。
- Shell 安装器包含 `.zprofile` cwd guard 标记、`/bin/pwd -P` 物理目录检查和原文件备份路径。
- dashboard launcher 在执行 tmux 前独立验证当前目录。

## 自动结果

```text
PASS  POSIX shell syntax for package scripts
PASS  Prompt structure, include graph, themes, assets, separation, and Zsh style keys
PASS  Zsh native syntax parse for syntax and fixed-dashboard layers
PASS  Zsh syntax-highlighting profile loads interactively
PASS  Starship native render for all three prompt profiles
WARN  tmux is installed but the current sandbox denied a validation socket; native parse skipped
PASS  Ghostty native validation for universal, macOS, and Linux configs

Summary: 6 passed, 1 warnings, 0 failed.
```

tmux 3.7b 已安装，但 Codex 沙箱拒绝创建或连接 tmux UNIX socket，因此本轮不能在沙箱内声称完成交互式 `source-file`。`self-check.sh` 会区分这种权限拒绝与真实解析错误；在普通终端中运行时会创建临时隔离 socket，原生断言 `status=2` 与 `status-position=top`。2.5.4 延续官方 `hook_session` 上下文，并按照当前手册限制状态内部对齐为 left/centre/right。

Ghostty 1.3.1 仍通过组合入口验证 universal、macOS 与 Linux 全部配置层；Starship 三份 TOML 均完成原生 render。

## 已定位的目标机启动顺序

目标机 Ghostty 与 dashboard 已完成前序修复；此前的启动错误来自更早执行的 `.zprofile`：

```text
~/.zprofile:5  eval $(/opt/homebrew/bin/brew shellenv)
```

Ghostty 继承的目录已被删除或不可读时，Homebrew 在 LUNI `.zshrc` 区块加载前已经报错。2.5.4 延续物理 cwd 检查，保留原有镜像变量和 `brew shellenv` 顺序，并对修改前文件建立时间戳备份。正确更新顺序为：

```sh
./install.sh
./install-shell.sh --fixed-dashboard --install-deps
```

当前窗口先执行 `cd ~`，再运行安装器。安装完成后状态舱会自动刷新；新建一个 Ghostty 标签页可同时验证 Homebrew 不再输出 cwd 错误。
