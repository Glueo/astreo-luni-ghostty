# Changelog

## 2.7.1

- Git 状态除 prompt 更新外，也会在 pane 重新获得终端焦点时重算，覆盖其他 pane、编辑器和外部进程造成的仓库变化。
- 焦点刷新由短生命周期助手完成，不引入常驻 watcher 或按秒 Git 轮询；安装器会同步更新已运行 tmux server 的助手路径。
- 回归测试覆盖焦点助手的 dirty/clean 状态转换，原生 tmux 验证检查 hook 安装与重复 source 的稳定性。
- README 改为面向能力、安装、状态字段和日常操作的项目说明，历史版本细节集中保留在本文件。

## 2.7.0

- 将固定状态层改为四行完整观测舱：身份顶轨、INSTRUMENT、EVIDENCE 和 LOC/OPERATOR CHANNEL 底轨。
- 移除百分比分区、align 区域和依赖裁切的硬编码长横线；使用 tmux `R` 重复格式、显示宽度与整数运算生成精确全宽边框。
- 新增 112/82/52 列响应式层级，并以 52–160 列、超长环境/分支/路径完成原生渲染回归。
- 移除 Codex/Claude 工具专属状态，让主题保持为独立、稳定的 ASTREO/LUNI 深空设施界面。
- 使用 `destroy-unattached on` 与 `exit-empty on` 原生管理隔离 session，显式清除旧 detach hook。
- 新增 `luni-session-cleanup.sh`，仅回收 detached 的 `workcell-*`，并在安装升级和新终端启动前执行。
- launcher 每次显式 source 当前 dashboard 配置，修复已有 tmux server 忽略新版 `-f` 配置的问题。
- 诊断脚本现在报告活动/遗留 session；自检验证多宽度闭合、底轨和 session 生命周期行为。
- Ghostty 命令面板和 Quick Terminal 进一步采用设施观测、校准、输入封闭与系统参数语义。
- 132 列以上增加由 tmux 内建 epoch 算术每秒换算的六位 UTC 儒略日期，不引入外部轮询进程。
- 将 Starship、dashboard bridge 与 LUNI 语法着色限定在 Ghostty/LUNI tmux 内，macOS Terminal.app 与其他终端恢复原生 shell 外观。
- 窄档单 pane 改为 `OBS CELL`，分屏后才显示有定位意义的 `CELL n`；同时恢复上一条命令状态码和 `● READY` 文案。
- 统一响应式标签语义，仅使用 `INSTRUMENT→INST`、`EVIDENCE→EVID`、`OPERATOR CHANNEL→OP CH` 的同源缩写，并把释放空间用于 Git state 与更长 LOC。
- Conda 上下文改为 `CONDA name · PY version`，包括 base，窄档也优先保留环境名与 Python。
- 时间标签由 OBS 改为 TIME，避免与 OBSERVATION CELL 重名；窄档 LUNI 后恢复与宽档相同的状态节点。
- 普通 TIME 在全部宽度统一显示秒。ARCHIVE 三档顶轨都以粉色 `ARCHIVE/ARCH/ARC HH:MM:SS` 显示当前历史视图顶行的 `top_line_time`；历史日期与时钟改从 tmux 的历史 ctime 字符串提取，避免 `%H/%M/%S` 被外层 strftime 错换成当前时间。132 列以上保留自适应深色 JD/TIME，由同一历史 epoch 同步换算六位 JD、日期与时间；原生 copy position/limit 移到第三行 `MEMORY TRACE/TRACE` 后，并关闭 pane 内重复提示。
- short LOC 改为带 `~/…/` 或 `/…/` 锚点的 root→leaf 顺序，并为仓库与当前目录分别保留截断预算。
- 浅色主题降低陶瓷背景亮度并去饱和黄绿、冰青、蓝紫与选区颜色，减少长时间使用的刺激感。
- pane 遥测改为单次批量写入并缓存已提交状态；字段没有变化时不再启动 tmux client 或强制刷新，瞬时写入失败会失效缓存并自动重试。
- Git 遥测由每次 prompt 的 4–5 个命令收敛为两个 porcelain v2 查询，同时覆盖 detached、unborn、linked worktree、ahead/behind、冲突与进行中操作。
- 修复 `terminal-features` 在每次新 workcell/reload 时追加错误数组项的配置增长；重复 source 后固定为 tmux 默认三项加一个 Ghostty feature entry。
- Ghostty 与 Shell 安装器只在最终内容变化时创建备份；重复安装相同版本不再无界累积时间戳备份，真实用户改动仍会先备份再迁移。

## 2.6.1

- 恢复三行闭合观测舱，让固定状态与滚动历史保持明确边界。
- LOC 移入独占的第三轨，新增 full/medium/short 路径模型，优先保留仓库名和当前叶子目录。
- 使用 tmux `width=%` 把三行划分为固定比例区域，避免 runtime、VCS 与右侧状态互相覆盖。
- 移除常驻 `SYS ZSH`；左区只显示活动环境、项目工具链或 `LOCAL WORKCELL`。
- 新增 Codex/Claude CLI 前台进程识别，以冰青/紫色 `INTELLIGENCE LINK` 状态替代运行 CLI 时不准确的 `READY`。
- ARCHIVE 宽屏状态扩展为 `ARCHIVE // MEMORY TRACE`，并使用紫色深层状态语义。
- LUNI 恢复黄绿色身份舱，身份标题改为 `ASTREO // DEEP-SPACE SYSTEMS`，输入区恢复低亮度 `[ INPUT ]`。

## 2.6.0

- 固定面板移除闭合边框、装饰性轨道和黄绿色身份底块，改为低噪声研究界面。
- 身份标题改为 `ASTREO / RESEARCH ENGINEERING`，固定和非固定 Prompt 的输入标签统一降为低亮度结构色。
- 新增基于 `client_width` 的信息优先级：按 110/96/82/72 列阶梯缩短或隐藏次要字段。
- 将上条命令非零状态从 `FAULT n` 更正为 `EXIT n`；`READY` 仅表示当前 pane 可以接受输入。
- 单 pane 时隐藏编号，多 pane 改用 `CELL n`；`ARCHIVE` 保留为紫色深层状态。
- 缓存 Python/Node/Rust/Go 版本检测，项目或虚拟环境未变时不再每个 prompt 重复启动工具链。
- Ghostty 命令面板改为动作优先命名，保留 LUNI 语义但提高搜索与扫读效率。

## 2.5.4

- 状态舱改为左/中/右三段观测轨道，移除全部内部竖线。
- 身份标题改为 `ASTREO // ORBITAL RESEARCH`，位置字段改为 `LOC`，消除双 WORKCELL。
- 删除固定 runtime padding；环境改为自然长度的 `SYS ZSH · PY …`。
- 中间 LOC/VCS 与右侧 OBS/CH 使用 tmux 官方 `align=centre/right` 状态格式。
- 结构标签统一为银灰粗体，数据再按坐标、VCS、工具链与健康状态使用人设语义色。
- 自检禁止重新引入 `│`、字符型 fill 或 status-format 中不受支持的 absolute-centre 样式。

## 2.5.3

- 将固定状态舱重排为 26 列前导舱格、9 列结构标签和独立数据区，WORKCELL/VCS 的分隔线、标签与数据起点完全对齐。
- 统一 WORKCELL/VCS 标签的黄绿色、粗体和留白；路径与 Git 数据只保留语义色差。
- 新增 17 列 runtime head，长环境名截断；语言工具链移到第三级数据舱。
- 在 `.zprofile` 最前方安装幂等、带备份的无效工作目录保护，早于用户现有 Homebrew `shellenv` 执行。
- launcher 增加第二层 cwd 检查，禁止把删除或不可读目录传给 tmux。
- 诊断脚本新增 cwd guard 检查，自检新增固定列与安装器安全结构回归。

## 2.5.2

- 修复 detached hook 在 tmux 3.7b 中展开为空目标、产生 `kill-session: -t expects an argument` 的问题。
- detached hook 改用 tmux 专用 `hook_session` 并检查目标后再清理会话。
- 使用唯一 session name 并移除 `new-session -A`，避免新终端重连到仍处于 ARCHIVE/copy mode 的旧 pane。
- 状态舱根据窗口宽度缩短身份标题，并将 WORKCELL 路径截为 38 列，确保闭合边框不会被长路径挤掉。
- 自检新增空目标 hook、旧会话重连和响应式路径三项回归检查。

## 2.5.1

- 将固定状态舱改为同高度的四角闭合双轨结构。
- 增加 READY/FAULT 状态节点、工业导轨和工具链分隔点。
- 新增完整字段字典 `STATUS-FIELDS.md`。
- Shell 安装器会检测仍在加载的 2.4.1 无效 `Export Session Log` 面板项，提示同时运行 Ghostty 安装器。
- 以 macOS tmux 3.7b 和当前官方格式语法为基线；自检包含原生 socket 解析路径，并能把沙箱拒绝与真实配置失败区分开。

## 2.5.0

- 增加可选的两行固定 LUNI 状态舱，将 WORKCELL、RUNTIME 与 VCS 从重复 Starship prompt 移到 tmux 顶部状态层。
- 顶部状态按活动 pane 实时更新目录、非 base Conda/venv、Python/Node/Rust/Go、Git 分支/操作/文件计数、耗时和退出码。
- 固定模式的 Starship 仅保留独立 `[ INPUT ] ❯`，不再把遥测面板写进每次滚屏。
- 状态舱使用 Ghostty ANSI 语义色，Light/Dark 切换时自动保持黄绿工业节点、青蓝数据与紫色深层状态映射。
- 使用独立 `tmux -L astreo-luni` socket，不读取或覆盖用户自己的 tmux 配置，也不会嵌套已有 tmux 会话。
- 增加 `luni-log`，从 tmux pane 导出完整会话历史。
- 安装器新增 `--fixed-dashboard`、`--classic-prompt`，并在固定模式的依赖安装中加入 tmux。
- 固定模式继续关闭 Conda `changeps1`，避免 Miniconda 在提示符前重复插入 `(base)`；命名环境统一显示于 RUNTIME。
- 自检新增第三套 Starship 配置、固定状态结构/隔离检查和 tmux 原生解析路径。

## 2.4.2

- 定位并移除 Ghostty 1.3.1 无法接受的自定义命令面板项 `action:write_scrollback_file:open`。
- 将其余自定义命令面板字段统一为 Ghostty 的规范化引号格式。
- 将完整滚屏导出保留为 `Cmd/Ctrl + Shift + E` keybind，功能不丢失。
- 自检改用 `ghostty +validate-config --config-file=validate-all.ghostty`，一次加载并验证 universal、macOS、Linux 使用的全部配置层。
- 自检可直接发现 macOS 应用包内的 Ghostty，不再要求 `ghostty` 已进入 PATH。
- 对 Ghostty 1.3.1 命令行崩溃上报初始化的偶发进程崩溃仅重试崩溃状态；正常配置失败不会被重试或隐藏。

## 2.4.1

- 修复 macOS Python 3.9/3.10 缺少 `tomllib` 时，包级自检错误失败的问题。
- TOML 后端现在依次尝试 `tomllib`、`tomli` 和 pip 内置的 `tomli`。
- 在以上模块均不可用时，使用零依赖的顶层 Prompt 格式兼容读取器；不要求用户安装 Python 包。
- 统一通过 `loads(str)` 调用 TOML 后端，兼容旧版 `tomli` 与 `tomllib` 对文件对象模式的差异。
- 在 macOS Python 3.9.6 上重新完成静态、Zsh、语法高亮、Starship 和 Ghostty 原生检查。

## 2.4

- 将浅色模式重建为低眩光陶瓷白 + 黄绿工业行动节点。
- 统一浅/深 ANSI 颜色语义，切换模式只改变亮度与对比度。
- macOS 原生 UI 改为跟随系统，终端标题栏仍根据终端背景亮度融合。
- Starship 改为 LUNI research-workcell：身份、workdir、runtime、VCS、分隔线、空行与独立输入通道。
- 增加 Git 行数 diff、非仓库 STANDBY、Node/Rust/Go/package/direnv/container、电量和内存等条件模块。
- 增加 compact prompt。
- 使用官方 main-highlighter 键扩展 Zsh 命令结构配色，并防止插件重复加载。
- 修复 `.zshrc` 标记错误时仍提前复制配置的行为。
- 拆分 macOS/Linux 快捷键，避免 macOS-only `global:` 前缀进入 Linux。
- Ghostty 安装改为 `astreo-luni/` 命名空间及托管 include block，不再删除用户通用目录或整体替换主配置。
- 增加 `astreo-luni.local.ghostty` 本机覆盖点、时间戳备份、自检和诊断。
- 更新浅色/深色轨道资源与全部文档。

## 2.3

- 修复 macOS 上只复制 Starship 配置、却没有写入初始化语句的问题。
- 加入 Homebrew 依赖安装、Zsh 命令语义着色与 shell 诊断。

## 2.2

- 加入 Cascadia Code 字符网格、Cascadia Mono 原生 UI 标题和双暗色控制台方案。

## 2.1

- 通过 Starship 增加独立 workdir、Conda、Python 与 Git 信息。

## 2.0

- 将初始配色扩展为平台、工作流、交互、安全和可选天文层。
