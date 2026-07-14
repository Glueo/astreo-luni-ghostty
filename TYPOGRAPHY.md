# 字体与命令语义层

Ghostty 控制字符网格所使用的字体；`zsh-syntax-highlighting` 控制网格内不同字符范围的颜色、粗细、斜体和下划线。后者不能按命令语义切换 font family。

因此本配置使用：

1. Cascadia Code：整个终端字符网格；
2. Cascadia Mono：Ghostty 原生窗口与标签标题；
3. Zsh 语义着色：区分命令、选项、字符串、赋值、替换、重定向与错误。

```text
python analysis.py --input prices.parquet --window 20 2> errors.log
^^^^^^ neutral     subdued neutral        subdued neutral violet neutral
```

普通参数和路径保持中性，只有结构节点改变颜色，避免长命令变成彩虹条。

`ZSH_HIGHLIGHT_MAXLENGTH=2048` 限制极长命令的重绘开销；当 Oh My Zsh、Zinit 或其他框架已经加载高亮插件时，LUNI 层只更新样式数组，不重复挂接 ZLE hooks。
