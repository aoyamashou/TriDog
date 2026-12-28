# 设置面板 + 隐藏「保护覆盖」Live Activity PRD

- 来源：2026-12-28 与用户的会话
- 改什么、为什么：
  1. 菜单栏菜单过长，把大部分选项移入设置面板（卡片式分区）。菜单只留：权限警告、设置…、开机自动启动、隐藏『保护覆盖』Live Activity、隐藏菜单栏图标、退出。
  2. JIS 键盘专用项（英数／かな）单独成卡片「JIS 键盘专用设置」，并致谢 @hakupao（PR #1）。
  3. 新增「右 ⌘ 切换到」选项（默认日语，行为不变）。
  4. 「切换后刷新焦点」说明文案收进「?」（悬停显示提示，点击显示气泡）。
  5. 新增「隐藏『保护覆盖』Live Activity」（macOS 27.3+）：参考 syscl/NoLive（GPL-3.0）的原理独立重写，不使用其代码；见 `Sources/LiveActivityHider.swift`。
- 边界：不改切换输入法的核心逻辑；Live Activity 只做“全部隐藏”，不做按 App 设置；用到私有接口，不上架 App Store。
- 实现：`Sources/SettingsWindow.swift`、`Sources/LiveActivityHider.swift`，`build.sh` 编译多文件。已实现，见 v1.1 发版提交。
