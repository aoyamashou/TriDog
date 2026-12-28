# 三语狗输入快切 TriDog

**中文** | [English](README.en.md) | [日本語](README.ja.md)

<img src="Resources/banner.png" alt="TriDog banner">

<img src="Resources/TriDog-promo.gif" alt="TriDog demo" width="420">

一个 macOS 菜单栏小工具：**单击修饰键，直接切换到指定输入法**。适合同时使用中文、日语、英语三种输入法的人，不用再反复按 ⌃Space 轮换。

## 功能

- **单击修饰键，直接切换输入法**：左 ⌘、右 ⌘、左右 ⇧ 各对应一个输入法，不用再按 ⌃Space 轮换（见下表）。
- **不再「切到中文却打出英文」**：0.9.2 起，TriDog 让前台应用自己切换输入法，解决了这个 macOS 老问题。原理见「技术原理」。
- **F1–F12 / Home / End / PageUp / PageDown 自定义映射**：把这些键映射成任意按键组合（如 ⌘C、⇧⌘4）。只在单独按下（可带 Fn）时触发，按住 ⌘⌥⌃⇧ 时保持原样。
- **JIS 键盘**：空格两边的「英数」「かな」键可切换到任意输入法（0.10.0 起）。
- **隐藏「保护覆盖」Live Activity**：macOS 27.3+ 可选，隐藏菜单栏里的 Live Activity 和常驻图标。
- 缺权限时给出提示、开机自动启动、可隐藏菜单栏图标、可记录诊断日志。

| 单击 | 切换到 |
|---|---|
| 左 ⌘ | 中文输入法，**可在设置中自己选择**（默认清歌输入法；没装清歌时自动用列表里的第一个） |
| 右 ⌘ | 日语（罗马字输入），**可在设置中自己选择** |
| 右 ⇧ 或 左 ⇧ | 英语 ABC，**可在设置中自己选择用左 ⇧ 还是右 ⇧**（默认右 ⇧） |

只有「按下后什么都没做就松开」才算单击。⌘C、⌘ 加鼠标点击、用 Shift 输入大写字母都不会触发切换。修饰键单击切换面向 US 配列键盘设计。

## 下载与安装

用 Homebrew（[自用 tap](https://github.com/aoyamashou/homebrew-tap)）安装：

```bash
brew install --cask aoyamashou/tap/tridog
```

Homebrew 6 起第三方 tap 需要信任，用上面的完整名安装时只信任这一项（[Tap Trust](https://docs.brew.sh/Tap-Trust)）。应用已用 Developer ID 签名并通过 Apple 公证，安装后可直接打开，然后按下面第 3 步授权。

或手动安装：

1. 从 [Releases](https://github.com/aoyamashou/TriDog/releases) 下载最新的 `TriDog-x.x.x.zip`，解压后把 `TriDog.app` 拖到「应用程序」文件夹。
2. 首次打开：应用已通过 Apple 公证，双击即可。如果仍然打不开（例如提示「已损坏」），在终端里运行下面的命令解除隔离，然后再打开：

   ```bash
   xattr -dr com.apple.quarantine /Applications/TriDog.app
   ```

3. 在「系统设置 → 隐私与安全性 → **辅助功能**」里允许 TriDog（首次启动会弹出提示）。没有这个权限，切换和按键映射都不会生效。如果设置里的「权限检查」显示「输入监控」未授权，也一并允许。

运行要求：Apple Silicon Mac，macOS 13 或更新。

## 菜单与设置

点击菜单栏的 ♻ 图标，菜单里只有：

- **⚠️ 权限提示**：缺少「辅助功能」（macOS 27.3 起叫「系统与 App 保护覆盖」）或「输入监控」权限时，菜单顶部会出现警告和跳转按钮。
- **设置…**：打开设置面板，其余选项都在里面（见下）。
- **开机自动启动**（默认关闭）：登录 macOS 时自动启动 TriDog。建议先把 App 放进「应用程序」文件夹再打开。如果系统要求确认，会自动打开「系统设置 → 通用 → 登录项」。
- **隐藏『保护覆盖』Live Activity**（仅 macOS 27.3+，默认关闭）：见下方说明。
- **隐藏菜单栏图标**：点击后菜单栏图标消失，程序继续在后台工作。想让图标回来，再启动一次 TriDog（在「应用程序」或 Launchpad 里打开）即可。手动启动时一定会显示图标；开机自动启动时会尽量保持隐藏，但这一点取决于系统是否把这次启动识别为登录项，不一定每次都生效。图标隐藏期间如果想退出，请在「活动监视器」里结束 TriDog。
- **退出**

### 设置面板

设置面板分成几块卡片：

- **按键与权限**：按键映射（F1–F12）、权限检查。
- **输入切换**：
  - **左 ⌘ / 右 ⌘ 切换到**：从已启用的输入法中选择（右 ⌘ 默认日语）。左 ⌘ 的列表不包含 ABC 等英文键盘和苹果自带的日语输入法。
  - **切换到英文 (ABC) 的按键**：左 ⇧ 或右 ⇧。
  - **切换后刷新焦点**（默认关闭）：从 0.9.2 起一般不需要打开，鼠标移到「?」上或点击可看说明。打开后，切换时焦点会离开当前窗口约 30ms 再回来；开着的菜单、弹出框和 Raycast、Tinycast 这类浮窗可能因此关闭。
- **JIS 键盘专用设置**：「英数」键、「かな」键分别切换到「不接管（系统默认）」、ABC、日语或任意已启用的输入法。带 ⌘⌃⌥⇧ 的组合不接管。部分外接 JIS 键盘（如罗技 MX Mechanical 的 Mac 模式）上，「かな」右边的「カタカナ/ひらがな/ローマ字」键不发送任何信号，无法使用。此功能由 [@hakupao](https://github.com/hakupao) 贡献。
- **系统**：隐藏「保护覆盖」Live Activity（同菜单里的开关）。
- **诊断**：**记录诊断日志**（默认关闭）。打开后，每次切换的情况会记录到 `~/Library/Logs/TriDog.log`（只记录输入源和前台应用的 ID，不记录你输入的内容），并出现「标记：刚才输入异常」和「在访达中显示日志」按钮。

## 隐藏「保护覆盖」Live Activity（macOS 27.3+）

macOS 27.3 起，被授予「系统与 App 保护覆盖」的 App 会在菜单栏显示 Live Activity，并留下一个常驻的菜单栏图标。打开这个开关后，TriDog 会把它们隐藏：通过系统的偏好设置把相关 App 标记为不显示 Live Activity，并把 Control Center 里对应的菜单栏项设为不显示。首次开启需要在弹出的两个文件选择面板里各选一次对应的文件（不需要「完全磁盘访问」）。关闭开关会恢复系统默认。

这个功能用到了系统的非公开接口，macOS 小版本更新后可能失效。原理参考了 [syscl/NoLive](https://github.com/syscl/NoLive)（GPL-3.0），TriDog 里的实现是独立重写的，没有使用它的代码。

## 技术原理：为什么会打出英文，又是怎么解决的

### 原因

切换输入法的公开接口是 `TISSelectInputSource`。像 TriDog 这样**没有键盘焦点的后台进程**调用它时，系统会：

1. 先把新输入法设为全局的当前输入源（菜单栏图标立刻改变）；
2. 然后才通知前台应用。

这两步和输入法框架 InputMethodKit 发生竞态：第三方输入法的 `IMKInputController` 收到 `activateServer:` 后，1–4 毫秒内又收到 `deactivateServer:`。前台应用里于是没有任何激活的输入法，按键直接以英文上屏，直到切换焦点。

输入法自身无法补救：被停用后它收不到任何按键。我们试过让输入法忽略这次过早的停用，完全无效。所以只能在**发起切换的一方**解决。

### 解法

系统自带的输入法菜单没有这个问题，因为它是请前台应用自己切换。TriDog 走同一条路：

1. 用 `CPSGetKeyFocusProcess` 找到拥有键盘焦点的进程（不一定是最前面的应用，比如 Spotlight 这类浮窗）；
2. 连接该进程的 Text Services Manager 端口 `com.apple.tsm.portname`；
3. 发送消息 ID `7`，内容是目标输入源；同步等待回复，最多 0.3 秒。

应用在自己的进程内完成切换，没有「先全局、后通知」的时间差，也不需要移动焦点。

```
TISSelectInputSource  :  TriDog ──▶ system-wide commit ──▶ notify app ──▶ IME: activate → deactivate (1–4 ms) ✗
TSM port (message 7)  :  TriDog ──▶ focused app ──▶ app switches ──▶ IME: activate ✓
```

### 实测

用一个只记录日志的最小输入法在 macOS 27.2 上测试，切换后打字能进入输入法的次数：

| 应用 | `TISSelectInputSource` | TSM 端口 |
|---|---|---|
| Chrome | 1/20 | 20/20 |
| 文本编辑 | 2/20 | 20/20 |

### 限制

- 用到的是 macOS **私有接口**（运行时用 `dlsym` 查找），未来的系统版本可能失效。失效或请求失败时自动退回 `TISSelectInputSource`，不会崩溃，但问题可能重现。
- 只对通过 TriDog 的切换有效。ABC 等键盘布局没有这个问题，仍用公开接口。
- 回退时仍可使用旧办法：再按一次同一个键重新激活，或打开「切换后刷新焦点」。
- 想关掉新方式：`defaults write io.github.aoyamashou.tridog useTSMPort -bool NO`

实现见 `Sources/main.swift` 的 `selectViaTSMPort`。这条路线参考了以下项目的分析：

- [laishulu/macism#35](https://github.com/laishulu/macism/pull/35)
- [Hammerspoon/Hammerspoon2#610](https://github.com/Hammerspoon/Hammerspoon2/issues/610)

## 小建议

如果觉得一键切换好用，可以把系统自带的切换输入法快捷键取消掉，免得误触：打开「系统设置 → 键盘 → 键盘快捷键… → 输入法」，取消勾选「选择上一个输入法」（⌃Space）和「选择输入法菜单中的下一个输入法」（⌃⌥Space）。

## 键位不合习惯？

如果这套键位不符合你的习惯（比如想用别的键，或者想切到别的输入法），请自行克隆本仓库，让你的 AI agent（如 Claude Code）去改。主要逻辑在 `Sources/main.swift`（设置面板在 `Sources/SettingsWindow.swift`，Live Activity 隐藏在 `Sources/LiveActivityHider.swift`），改起来很简单：

```bash
git clone https://github.com/aoyamashou/TriDog.git
```

## 从源代码构建

只需要 Xcode Command Line Tools，不需要装 Xcode：

```bash
./build.sh
open build/TriDog.app
```

`build.sh` 默认使用钥匙串里的 **Apple Development** 证书签名。使用固定证书的好处是：更新版本后，「辅助功能」和「输入监控」的授权不会失效，不用重新授权（如果用 ad hoc 签名，每次构建签名都会变）。想用别的证书，运行 `SIGN_IDENTITY="证书名称" ./build.sh`；找不到证书时会直接报错。

日语和 ABC 的输入法 ID 写在 `Sources/main.swift` 顶部。图标由 `Scripts/make-icon.swift` 生成。

## 友情项目

这两个项目的作者在输入法和 Claude 模型使用方面给了我非常多的指导，大家有兴趣也可以看看他们的项目：

- [水杉输入法 MSIME](https://github.com/metasequoiaime/msime)：开源的多平台中文输入法，支持 Android、iOS、macOS、Linux、Windows 和 HarmonyOS，各平台共用同一套 Rust 输入引擎。
- [QDuo](https://github.com/XueshiQiao/qduo)：macOS 划词工具，在任意 App 里选中文字，光标旁就会弹出你自定义的操作（翻译、润色、搜索、朗读、问 AI 等），结果直接写回原处。

## 致谢与许可

基于 iMasanari 的 [⌘英かな](https://github.com/iMasanari/cmd-eikana)（及 [dominion525 的 Apple Silicon 分支](https://github.com/dominion525/cmd-eikana)）改造。采用与上游一致的 [MIT License](LICENSE)。

- JIS 键盘「英数」「かな」自定义功能：[@hakupao](https://github.com/hakupao)（PR #1）。
- 「隐藏保护覆盖 Live Activity」的原理参考了 [syscl/NoLive](https://github.com/syscl/NoLive)（GPL-3.0），TriDog 的实现为独立重写。
