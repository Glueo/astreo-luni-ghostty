# 个性化覆盖矩阵

| 层 | 覆盖内容 |
|---|---|
| 双主题 | 独立背景、前景、光标、选择、搜索、分屏层级与完整 ANSI 0–15 |
| 角色配色 | 陶瓷白/银灰工程外层、近黑深空内层、黄绿行动节点、青蓝数据、克制紫色光谱 |
| 字体 | Cascadia Code 网格、Cascadia Mono 原生标题、fallback、ligature、字格/框线/图标/光标修正 |
| 窗口 | 内边距、初始尺寸、透明度、模糊、标签位置、尺寸提示、macOS 状态恢复与平台标题栏 |
| 交互 | 点击移动、滚动、选择策略、链接预览、剪贴板保护、纯视觉告警 |
| 工作流 | workdir 继承、Prompt 导航、SSH 环境/terminfo、长任务完成通知 |
| Quick Terminal | 居中工作单元、尺寸、自动隐藏、Space 行为、macOS 全局快捷键 |
| 命令面板 | LUNI 设施控制台、聚焦、分屏均衡、透明度、只读、滚屏导出、标签命名、配置操作 |
| Starship | 身份、独立 workdir、运行时、Conda/Python、VCS 文件与行数、资源告警、空行隔离输入 |
| 固定状态舱 | 四行完整闭合外框；LUNI/ASTREO、INSTRUMENT、EVIDENCE、LOC 与 MANUAL CHANNEL 按 pane 刷新且不进入滚屏 |
| 响应式渲染 | 112/82/52 列信息层级；按实际 window cell 数生成顶轨、底轨与侧壁，不依赖百分比裁切 |
| 状态字典 | OBS、INSTRUMENT、EVIDENCE、VCS、LOC、READY/EXIT/ARCHIVE 和 Input 的全部值与触发条件 |
| tmux 隔离 | 独立 socket、显式配置重载、原生 destroy-unattached、旧孤儿回收、历史导出、避免嵌套用户 tmux |
| 命令输入 | 命令、别名、选项、路径、字符串、赋值、替换、重定向、分隔符、注释与错误 |
| 安全 | 命名空间安装、保留用户目录、备份、托管标记检查、重复插件保护、粘贴保护、只读复核 |
| 可选天文层 | 稀疏轨道、观测节点和工程网格；默认关闭，不使用动画、shader 或大面积霓虹 |
| 编辑器 | Cursor / VS Code 中 Code/Mono 分层示例 |

## 有意保持默认的部分

协议兼容、冷门转义序列、调试后端、实验性 shader 和应用内部配色不被强行设值。把 Ghostty 的每个选项都显式覆盖会增加升级脆弱性，却不会提升角色辨识度。
