# Astreo / LUNI Ghostty 2.6.1 自检报告

**执行日期：** 2026-07-14  
**执行环境：** macOS、Python 3.9.6、Zsh 5.9、Starship 1.26.0、tmux 3.7b、Ghostty 1.3.1  
**结果：** 7 passed、0 warnings、0 failed。

## 本次新增检查

- 状态舱使用 `status = 3`、`status-position = top` 与三项 `status-format[]`，同时包含闭合四角、中间舱壁和独立 LOC 底轨。
- `READY` 表示可输入，上条命令非零状态独立显示为 `EXIT n`。
- 检查 `client_width`、full/medium/short 三种 LOC、`window_panes` 和 72/28、34/40/26、88/12 宽度分区。
- 检查 `pane_current_command`、`CODEX LINK` 与 `CLAUDE LINK`，防止智能协作状态在后续调整中丢失。
- Zsh runtime 工具链以 `·` 分隔，并且存在项目/环境缓存键；dashboard bridge 通过 Zsh 5.9 原生解析。
- 新增 `STATUS-FIELDS.md`，覆盖截图中全部字段和值。
- Shell 安装器包含旧 2.4.1 `Export Session Log` 检测，不会把“只升级了 Shell”误判成 Ghostty 已升级。
- 包内 Ghostty workflow 不包含无效 Export 面板项；完整滚屏导出仍由平台 keybind 保留。
- detached hook 改用专用 `#{hook_session}` 并带空值防护，不再使用普通 `#{session_id}`。
- launcher 不再使用 `new-session -A`，并为每个顶层 Ghostty 会话创建唯一 session。
- LOC 使用 72/52/32 列三种响应式预计算形态，窄屏优先保留仓库名和当前叶子目录。
- 从活动 LUNI 会话升级时，安装器会重新加载配置并取消 copy mode。
- dashboard 使用 identity/OBS、context/VCS/health 和 LOC 三行结构，并恢复承担历史分层职责的低亮度边框。
- 状态格式包含官方 `align=centre/right` 与 `width=%`，不使用字符型 fill 或 `absolute-centre`。
- Shell 安装器包含 `.zprofile` cwd guard 标记、`/bin/pwd -P` 物理目录检查和原文件备份路径。
- dashboard launcher 在执行 tmux 前独立验证当前目录。

## 自动结果

```text
PASS  POSIX shell syntax for package scripts
PASS  Prompt structure, include graph, themes, assets, separation, and Zsh style keys
PASS  Zsh native syntax parse for syntax and fixed-dashboard layers
PASS  Zsh syntax-highlighting profile loads interactively
PASS  Starship native render for all three prompt profiles
PASS  tmux native parse for three-row fixed dashboard
PASS  Ghostty native validation for universal, macOS, and Linux configs

Summary: 7 passed, 0 warnings, 0 failed.
```

tmux 3.7b 在授权的隔离 socket 中完成原生 `source-file`，展开三条状态格式，并断言 `status=3` 与 `status-position=top`。2.6.1 延续官方 `hook_session` 上下文，使用 `width=%`、left/centre/right 对齐与 `client_width` 条件格式。

Ghostty 1.3.1 仍通过组合入口验证 universal、macOS 与 Linux 全部配置层；Starship 三份 TOML 均完成原生 render。

## 已定位的目标机启动顺序

目标机 Ghostty 与 dashboard 已完成前序修复；此前的启动错误来自更早执行的 `.zprofile`：

```text
~/.zprofile:5  eval $(/opt/homebrew/bin/brew shellenv)
```

Ghostty 继承的目录已被删除或不可读时，Homebrew 在 LUNI `.zshrc` 区块加载前已经报错。2.6.1 继续使用物理 cwd 检查，保留原有镜像变量和 `brew shellenv` 顺序，并对修改前文件建立时间戳备份。正确更新顺序为：

```sh
./install.sh
./install-shell.sh --fixed-dashboard --install-deps
```

当前窗口先执行 `cd ~`，再运行安装器。安装完成后状态舱会自动刷新；新建一个 Ghostty 标签页可同时验证 Homebrew 不再输出 cwd 错误。
