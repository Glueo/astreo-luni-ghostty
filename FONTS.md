# Cascadia 字体分层

## 当前设计

- 终端字符网格：**Cascadia Code**，启用 `calt`，关闭 discretionary ligatures；
- Ghostty 原生窗口/标签标题：**Cascadia Mono**；
- 终端备用字体：JetBrains Mono。

Starship、输入命令、命令输出和终端内编辑器都属于同一字符网格。Ghostty 不能按语义把 Prompt 单元格换成 Cascadia Mono、把代码单元格换成 Cascadia Code。

## 可选整网格模式

在 `~/.config/ghostty/astreo-luni.local.ghostty` 中加入：

整个终端使用 Cascadia Mono：

```ini
config-file = astreo-luni/optional/terminal-cascadia-mono.ghostty
```

Cascadia Code 但关闭常见连字：

```ini
config-file = astreo-luni/optional/terminal-cascadia-code-no-ligatures.ghostty
```

## Cursor / VS Code

将 `editor/cursor-vscode-settings.json` 合并到编辑器配置：

- 源码编辑器使用 Cascadia Code + ligatures；
- 集成终端使用 Cascadia Mono，不启用 ligatures。

## 确认字体 Family Name

```sh
ghostty +list-fonts | grep -i cascadia
```

预期：

```text
Cascadia Code
Cascadia Mono
```

安装 NF/PL 变体时，用 Ghostty 实际列出的 family name 修改 `astreo-luni/profiles/common.ghostty`。
