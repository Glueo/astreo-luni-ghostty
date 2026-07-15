# 2.4–2.7.0 Bug Audit

## 已修复

1. **macOS UI 被强制为深色**：`window-theme` 改为 `system`；标签式终端标题栏仍依据终端背景亮度选择外观。
2. **浅色主题实质仍为深色**：重建为低眩光陶瓷白 + 黄绿工业节点，ANSI 色也按浅底重新计算。
3. **Prompt 状态与输入粘连**：拆分身份、workdir、runtime、VCS、分隔线和独立输入通道，并增加空行。
4. **Starship 信息不足**：补充 runtime/toolchain、direnv、容器、Git 操作、文件计数、行数 diff、后台任务、电量、内存与退出状态。
5. **非 Git 目录结构塌陷**：VCS 行显示低亮度 `STANDBY`，使视觉扫描位置保持稳定。
6. **高亮插件可能重复加载**：检测 `_zsh_highlight`；已加载时只更新样式，不重复 source。
7. **不平衡 `.zshrc` 标记可能吞掉后续内容**：安装前检查标记；错误时在安装依赖、复制配置之前退出。
8. **错误提示与真实行为不一致**：旧版在标记错误时已经复制 Starship 文件；现在保证 XDG/Shell 文件均不变。
9. **macOS-only `global:` 快捷键泄漏到 Linux**：拆分 cross-platform、macOS、Linux 三套 keybind 文件。
10. **macOS-only 字体加粗位于 common profile**：已移入 macOS profile。
11. **Ghostty 安装器删除通用 `profiles/assets/optional` 目录**：改为 `ghostty/astreo-luni/` 命名空间，保留用户同名目录和文件。
12. **Ghostty 安装会整体替换主配置**：改为托管 include block，并保留其他用户设置；升级前备份。
13. **旧版直接 include 路径残留**：迁移时只删除明确属于旧 Astreo 配置的 include 行。
14. **安装重复运行可能产生重复块**：Ghostty 和 Zsh 安装均通过标记替换，幂等测试通过。
15. **可选浅色水印引用深色资源**：分别提供浅色/深色轨道网格。
16. **缺少本机长期覆盖点**：加入可选 `astreo-luni.local.ghostty`，升级不覆盖。
17. **缺少包级验证**：加入 `self-check.sh`，安装器修改用户文件前先运行静态检查。
18. **macOS Python 3.9/3.10 缺少 `tomllib`**：2.4 会因此把有效配置判为失败；2.4.1 依次尝试 `tomllib`、`tomli`、pip 内置 `tomli`，最后使用零依赖 Prompt 格式读取器。
19. **滚屏导出自定义命令面板项无效**：Ghostty 1.3.1 接受 `write_scrollback_file:open` keybind，但会拒绝包含该动作的 `command-palette-entry`；2.4.2 移除无效面板项，并以 macOS `Cmd + Shift + E` / Linux `Ctrl + Shift + E` 保留功能。
20. **Ghostty 自检假阳性**：2.4.1 使用 `+show-config` 且隐藏诊断，只检查退出码；2.4.2 改用 `+validate-config --config-file=validate-all.ghostty`，一次加载三个平台入口使用的全部配置层，并自动发现 macOS 应用内二进制。只对 Ghostty 1.3.1 CLI 的进程崩溃状态有限重试，普通配置失败不会被掩盖。
21. **WORKCELL/RUNTIME/VCS 每条命令重复**：Starship 无法固定 prompt；2.5.0 增加两行 tmux 顶部状态层，并提供只含 INPUT 的 Starship profile。
22. **固定状态会污染用户 tmux**：改用独立 `astreo-luni` socket 与包内配置；不读取 `~/.tmux.conf`，已有 tmux 会话也不会被嵌套。
23. **固定状态丢失角色辨识度**：不是退化为原生窗口标题；保留 LUNI/ASTREO 身份块、工业行动色、数据色、深层状态色和按 pane 更新的多区结构。
24. **tmux 接管历史后 Ghostty 外层导出不完整**：增加 `luni-log`，直接导出当前 pane 的全部 tmux history。
25. **后安装 Miniconda 恢复 `(base)` 前缀**：安装器重新执行 `conda config --set changeps1 false`，并把托管块移回 `.zshrc` 末尾；命名环境由固定 RUNTIME 展示。
26. **状态舱只有左侧骨架、没有闭合**：2.5.1 使用两行四角闭合轨道，不增加装饰行；READY/FAULT 改为明确的行动/故障节点。
27. **只升级 Shell 后 Ghostty 仍报旧面板错误**：Shell 安装器检测活动 workflow 中的 2.4.1 `Export Session Log` 项并提示运行 `./install.sh`；Ghostty 安装器负责命名空间内的原子升级。
28. **进入固定状态舱后无法输入**：2.5.1 的 detached hook 在无普通 current session 的上下文中可能把 `#{session_id}` 展开为空，并且 `new-session -A` 会重连仍在 copy mode 的旧会话；2.5.2 改用专用 `#{hook_session}`、显式空值防护和唯一 session name。
29. **长路径挤掉状态舱右边框**：2.5.2 根据 client 宽度切换长/短身份标题，并使用 tmux 原生格式修饰符把 WORKCELL 截为 38 列。
30. **WORKCELL/VCS 列与样式漂移**：2.5.2 的前导区仍按动态内容自然伸展；2.5.3 使用 26/9/17 固定列网格，两个结构标签统一黄绿色、粗体与数据起点。
31. **每次启动出现 Homebrew cwd 错误**：Ghostty 继承了已删除或不可读的目录，而用户 `.zprofile` 在第 5 行运行 `brew shellenv`；2.5.3 在原内容之前安装带备份的 cwd guard，并在 launcher 再次检查。
32. **固定列状态舱过于表格化**：2.5.3 造成双 WORKCELL、runtime 大块空白与多条僵硬竖线；2.5.4 改为 identity/LOC/OBS 与 SYS/VCS/health 两条三段观测轨道。
33. **屏幕像装饰性 HUD 而非研究工具**：2.6.0 移除闭合边框、对称轨道和绿色身份底块，保留低噪声信息层级。
34. **状态语义夸大**：上条命令非零退出不再称为 `FAULT`；独立显示 `EXIT n`，同时保留表示可输入的 `READY`。
35. **窄窗口只裁切字符、不管理优先级**：新增 110/96/82/72 列阶梯，按宽度缩短身份、隐藏工具链和 Git 次级证据。
36. **每个 prompt 重复启动工具链**：按项目根、环境和可执行文件路径缓存 Python/Node/Rust/Go 版本。
37. **取消边框后固定状态与滚动历史融合**：2.6.1 恢复三行闭合舱，并让 LOC 底轨承担与历史内容的分界。
38. **LOC 与身份/时间抢占同一行**：LOC 改用独立第三轨和 full/medium/short 路径模型，优先保留仓库与当前目录。
39. **多区动态内容在中心对齐处相互覆盖**：三行改用 tmux 百分比 `width` 区域，runtime、VCS、耗时和 READY 各自裁切，不再互相覆写。
40. **常驻 `SYS ZSH` 对非 shell 专业用户无决策价值**：左区改为实际环境/工具链，并在 Codex/Claude 运行时转为智能协作通道。
41. **百分比分区仍会吞掉右上角和右下角**：2.6.1 把闭合字符放在百分比区域末列，取整、动态字段和 Unicode 宽度会让 `╮/╯` 成为首要裁切对象；2.7.0 改为固定左右片段，并以实际 `window_width` 计算重复 cell。
42. **LOC 底轨只是一段等待裁切的硬编码横线**：2.7.0 增加独立第四行，底轨由精确重复格式生成，LOC 与 `MANUAL CHANNEL` 之间始终存在真实连续边框。
43. **工具专属状态增加复杂度却不能可靠识别包装进程**：Codex/Claude 可能在 tmux 中显示为 `node` 或 shim；2.7.0 移除全部工具专属分支，让终端人格只依赖 ASTREO/LUNI 自身结构。
44. **唯一 session 名仍会积累 detached 孤儿**：`-f` 只在 tmux server 首次启动时读取，旧 hook 可能长期驻留；2.7.0 每次 launcher 显式 source 配置，使用 `destroy-unattached on`，并安全清扫 detached 的 `workcell-*`。
45. **每次 prompt 启动十多个 tmux client**：17 个 pane option 原先逐项写入且无状态去重；2.7.0 改为单次 command queue，未变化时零 client/零 refresh，批量失败时失效缓存并重试。
46. **重复 source 造成 server 配置增长**：旧 `terminal-features` 使用错误的逗号追加语法，把 Ghostty feature 拆成多个 pattern 并持续累积；现在重复加载后恒定为四项。
47. **重复安装造成备份无界增长**：Shell 与 Ghostty 安装器原先即使最终内容相同也生成备份；现在先 staging/比较，仅真实变化时备份，已有备份不会被静默删除。

## 构建环境已执行的验证

- 所有 `.sh` 的 POSIX shell 语法；
- 三份 Starship 配置的多后端 TOML/Prompt 结构解析；
- 相对于包含文件的递归 Ghostty include 图；
- 主题必需键、ANSI 0–15、HEX 格式、前景/背景对比与明暗角色；
- 可选资源不逃逸命名空间且文件存在；
- macOS `global:` 快捷键与 Linux/common 隔离；
- Prompt 存在独立 workdir、全宽分隔、空行与 INPUT 区；
- 所有 Zsh 高亮键属于官方 main highlighter 键集合；
- 自定义命令面板项使用规范字段引号，且不包含 Ghostty 1.3.1 拒绝的滚屏动作；
- Ghostty 安装器保留用户自建 `profiles/` 与 `assets/`；
- Ghostty 与 Shell 安装器重复运行两次均只保留一个托管块；
- 不平衡标记时安装器退出，原文件及目标 XDG 目录不被修改。
- 固定 dashboard 存在四项 `status-format[]`、完整顶/底轨、pane 级状态字段与独立 socket guard；
- tmux 可用时，在临时 socket 中原生 source 配置并读取 `status=4`、`status-position=top` 与 `destroy-unattached=on`；
- 对 52、64、72、82、90、112、120、160 列注入超长环境、Git 和 LOC，逐行验证显示 cell 数、四角和侧壁；
- 原生验证旧 orphan sweep 只删除 detached `workcell-*`，并确认未来 detached session 由 tmux 自动销毁。
- 原生验证两个 attached workcell 可独立关闭，最后一个 client 离开后 session、server 与 pane 子进程全部退出；attached workcell 与 detached 非 workcell 均不会被 sweep 误删。
- 行为回归覆盖批量写入、零变化 refresh、失败重试、特殊字符、porcelain v2 的 detached/unborn/worktree/ahead/behind/conflict/operation，以及 100 次更新后的有界状态。
- 隔离 HOME 中连续运行安装器，确认 no-op 安装不增加备份、真实改动仍保留一份备份。

## 原生运行边界

构建环境现已实际完成：

- Zsh 5.9 原生语法解析；
- zsh-syntax-highlighting 0.8.0 隔离交互加载；
- Starship 1.26.0 的 classic、compact 与 fixed 三套 prompt 原生渲染；
- 临时 Git/Python/Conda 场景渲染；
- Ghostty 与 Shell 安装器的隔离、幂等、迁移和 fail-closed 回归测试。

2.4.2 已在 macOS Python 3.9.6 上验证 pip 内置 `tomli`，并使用 Ghostty 1.3.1 的 `/Applications/Ghostty.app` 实际二进制对 universal、macOS、Linux 三个入口完成 `+validate-config` 原生验证。完整结果见 `SELF-CHECK-REPORT.md`。

2.7.0 已在 tmux 3.7b 上完成四行状态格式、多宽度闭合渲染、旧孤儿清扫与原生 `destroy-unattached` 生命周期验证。
