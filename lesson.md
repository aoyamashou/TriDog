
### 执行本项目任务时，如果遇到以下情况，必须在 `lesson.md` 中追加一条记录：
  
  - 踩坑：工具、命令、环境或依赖的行为与预期不符，耗费了排查时间
  - 犯错：自己的操作导致错误结果、需要返工或被用户纠正
  - 隐性约定：从用户反馈中学到、代码里看不出来的项目规则
  
  ### 记录要求：
- 只追加到文件末尾，不修改或删除已有条目
- 每条按固定格式书写（见 lesson.md 顶部的模板）
- 只记录事实和解决方法，不记录密钥、token 或个人隐私信息
- 追加前先读取文件末尾，避免与其他 Agent 的记录重复

# Lessons Learned

<!-- 格式：## [日期] 简短标题 -->
<!-- 类型：踩坑 / 犯错 / 约定 -->

## [2026-11-13] 示例：某命令需要指定工作目录
- 类型：踩坑
- 现象：在仓库根目录执行 `make test` 报找不到模块
- 原因：测试脚本依赖 `services/api` 下的相对路径
- 正确做法：先 `cd services/api` 再执行
- 来源 Agent：Claude Code
## [2026-12-11] 后台进程调用 TISSelectInputSource 切换中文输入法会失效
- 类型：踩坑
- 现象：菜单栏已切到第三方中文输入法，打字仍是英文
- 原因：系统先全局确定新输入源、后通知前台应用，输入法 activate 后 1–3ms 即被 deactivate
- 正确做法：向键盘焦点进程的 `com.apple.tsm.portname` 端口发消息 ID 7（见 `selectViaTSMPort`），失败再回退 TIS
- 来源 Agent：Claude Code
## [2026-12-28] AppKit 设置面板布局：NSBox 撑不开高度、约束需先入同一视图树
- 类型：踩坑
- 现象：设置窗口点开后不显示（菜单动作里抛异常被 AppKit 吞掉，只在 `log show` 里能看到）；改好后卡片内容重叠、窗口高度偏小
- 原因：①`widthAnchor.constraint(equalTo:)` 在两个视图还没进同一父视图时激活会抛 NSGenericException；②NSBox 的 contentView 不参与 fittingSize
- 正确做法：先组装视图再激活约束；卡片用自定义 NSView（`CardView`）并把内容用约束贴边。菜单动作里“没反应”时先查 `/usr/bin/log show --predicate 'process == "TriDog"' | grep Exception`
- 来源 Agent：Claude Code
## [2026-12-28] 菜单栏图标太多时 TriDog 图标会被挤到刘海后面，自动化点不到
- 类型：踩坑
- 现象：System Events 报 `menu bar 1` 无效索引；屏幕上看不到 TriDog 图标
- 原因：菜单栏第三方图标过多，新启动的图标被挤出可视区
- 正确做法：验证设置窗口时，用 scratchpad 里的临时副本（启动 1 秒后调用 `SettingsWindowController.shared.show()`），不要改仓库代码
- 来源 Agent：Claude Code
