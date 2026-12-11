# TriDog (三语狗输入快切)

[中文](README.md) | **English** | [日本語](README.ja.md)

<img src="Resources/banner.png" alt="TriDog banner">

<img src="Resources/TriDog-promo.gif" alt="TriDog demo" width="420">

A tiny macOS menu bar app: **tap a modifier key to jump straight to a specific input method**. Made for people who type in Chinese, Japanese and English and are tired of cycling with ⌃Space.

> **Scope:** modifier-tap switching is designed for US-layout keyboards. On JIS (Japanese) keyboards, the 英数 / かな keys next to the space bar can also be set to switch to any input method (since 0.10.0, see **Menu**).

| Tap | Switches to |
|---|---|
| Left ⌘ | A Chinese input method, **your choice from the menu** (default: Qingg / 清歌输入法, or the first available one if Qingg isn't installed) |
| Right ⌘ | Japanese (Romaji) |
| Right ⇧ or Left ⇧ | English (ABC). **Choose Left ⇧ or Right ⇧ in the menu** (default: Right ⇧) |

Only a clean tap counts: press and release with nothing in between. ⌘C, ⌘-click and typing capitals with Shift never trigger a switch.

## 0.9.2: "switched to Chinese but still typing English" is fixed

The menu bar shows the Chinese input method, yet you get English. TriDog 0.9.2 fixes this long-standing macOS problem: it now asks the focused app to switch itself instead of switching from the background. See **How it works** below.

## Install

With Homebrew ([personal tap](https://github.com/aoyamashou/homebrew-tap)):

```bash
brew install --cask aoyamashou/tap/tridog
```

Since Homebrew 6, third-party taps require trust; installing by the full name above trusts only this item ([Tap Trust](https://docs.brew.sh/Tap-Trust)). The app is self-signed and not notarized: if macOS blocks the first launch, click **Open Anyway** under **System Settings → Privacy & Security**, then follow step 3 below.

Or install manually:

1. Download the latest `TriDog-x.x.x.zip` from [Releases](https://github.com/aoyamashou/TriDog/releases), unzip it, and move `TriDog.app` to Applications.
2. This is a hobby project and is not notarized by Apple, so macOS may block it on first launch. Right-click it and choose **Open**.
   If it still won't open (for example, macOS says it is "damaged"), run this in Terminal to remove the quarantine flag, then open it again:

   ```bash
   xattr -dr com.apple.quarantine /Applications/TriDog.app
   ```

3. Allow TriDog under **System Settings → Privacy & Security → Accessibility** (you are prompted on first launch). Without it, neither switching nor key mapping works. If **Permission Check…** in the menu shows Input Monitoring as missing, allow that too.

Requires an Apple Silicon Mac running macOS 13 or later.

## Menu

Click the ♻ icon in the menu bar:

- **Refocus after switching** (off by default): only takes effect when TriDog falls back to the old switching method (see **How it works** below), so you normally don't need it. With this on, focus leaves the window for about 30 ms and comes back; open menus, popovers and floating windows such as Raycast or Tinycast may close.
- **Launch at Login** (off by default): starts TriDog automatically when you log in. Move the app to Applications before turning this on. If macOS asks for approval, TriDog opens **System Settings → General → Login Items** for you.
- **Hide Menu Bar Icon**: removes the icon from the menu bar while TriDog keeps running in the background. To bring it back, launch TriDog again (from Applications or Launchpad). A manual launch always shows the icon. When TriDog starts automatically at login it tries to stay hidden, but that depends on macOS identifying the launch as a login item and may not work every time. If the icon reappears after login, just choose Hide Menu Bar Icon again. To quit while the icon is hidden, end TriDog in Activity Monitor.
- **Write Diagnostic Log** (off by default): records each switch to `~/Library/Logs/TriDog.log` (only input source IDs and the frontmost app's ID, never what you type). When on, the menu also shows **Mark: Input Just Went Wrong** and **Show Log in Finder**. Click the mark the moment a problem happens so it can be matched against the log.
- **Left ⌘ switches to**: choose from your enabled input methods. English keyboard layouts like ABC and Apple's Japanese input method are not listed.
- **Key for English (ABC)**: Left ⇧ or Right ⇧.
- **JIS 英数 Key Switches To / JIS かな Key Switches To**: choose **Don't Override (system default)**, ABC, Japanese, or any enabled input method. Combinations with ⌘⌃⌥⇧ are never taken over. On some external JIS keyboards (e.g. Logitech MX Mechanical in Mac mode), the カタカナ/ひらがな/ローマ字 key right of かな sends nothing, so it can't be used. Contributed by [@hakupao](https://github.com/hakupao).
- **About / Quit**

Menu labels follow your system language (Chinese, Japanese, or English).

## How it works: why you got English, and the fix

### The cause

The public API for switching is `TISSelectInputSource`. When a **background process without keyboard focus** (such as TriDog) calls it, macOS:

1. first commits the new input source system-wide (the menu bar icon changes at once),
2. and only then tells the focused app.

This races with InputMethodKit: a third-party input method's `IMKInputController` gets `activateServer:` and then `deactivateServer:` 1–4 ms later. The focused app is left with no active input method, so keys come out as English until focus changes.

The input method can't repair this itself: once deactivated it receives no keys. We tried having an input method ignore the premature deactivation and it made no difference. The fix has to be on the **side that initiates the switch**.

### The fix

The system's Input menu doesn't have this problem because it asks the focused app to switch. TriDog takes the same route:

1. find the process with keyboard focus using `CPSGetKeyFocusProcess` (not always the frontmost app, e.g. Spotlight-style panels);
2. connect to its Text Services Manager port, `com.apple.tsm.portname`;
3. send message ID `7` carrying the target input source, and wait for the reply (0.3 s at most).

The app switches inside its own process, so there is no gap between "commit" and "notify", and focus never moves.

```
TISSelectInputSource  :  TriDog ──▶ system-wide commit ──▶ notify app ──▶ IME: activate → deactivate (1–4 ms) ✗
TSM port (message 7)  :  TriDog ──▶ focused app ──▶ app switches ──▶ IME: activate ✓
```

### Measurements

With a minimal logging-only input method on macOS 27.2, trials where typing right after the switch reached the input method:

| App | `TISSelectInputSource` | TSM port |
|---|---|---|
| Chrome | 1/20 | 20/20 |
| TextEdit | 2/20 | 20/20 |

### Limits

- It relies on **private macOS APIs** (looked up at run time with `dlsym`) that a future release may break. If they are missing or the request fails, TriDog falls back to `TISSelectInputSource`: no crash, but the problem may return.
- Only switches made by TriDog benefit. Keyboard layouts such as ABC aren't affected and still use the public API.
- In the fallback case the old workarounds still apply: press the same key again to re-activate, or turn on **Refocus after switching**.
- To disable the new path: `defaults write io.github.aoyamashou.tridog useTSMPort -bool NO`

See `selectViaTSMPort` in `Sources/main.swift`. The approach draws on the analysis in:

- [laishulu/macism#35](https://github.com/laishulu/macism/pull/35)
- [Hammerspoon/Hammerspoon2#610](https://github.com/Hammerspoon/Hammerspoon2/issues/610)

## Tip

If you like one-tap switching, you can turn off the built-in input switching shortcuts so you don't trigger them by accident: open **System Settings → Keyboard → Keyboard Shortcuts… → Input Sources** and uncheck **Select the previous input source** (⌃Space) and **Select next source in Input menu** (⌃⌥Space).

## Different key preferences?

If this layout doesn't suit you (other keys, other input methods), clone this repo and have your AI agent (e.g. Claude Code) change it. All the logic lives in one file, `Sources/main.swift`:

```bash
git clone https://github.com/aoyamashou/TriDog.git
```

## Build from source

Only the Xcode Command Line Tools are needed, not the full Xcode:

```bash
./build.sh
open build/TriDog.app
```

By default `build.sh` signs with an **Apple Development** certificate from your keychain. A fixed certificate means the Accessibility and Input Monitoring permissions stay valid across updates, with no need to re-authorize (an ad hoc signature changes with every build). To use another certificate, run `SIGN_IDENTITY="Certificate Name" ./build.sh`. The script stops with an error if no certificate is found.

The Japanese and ABC input source IDs are defined at the top of `Sources/main.swift`. The icon is generated by `Scripts/make-icon.swift`.

## Credits & License

Based on [⌘英かな (cmd-eikana)](https://github.com/iMasanari/cmd-eikana) by iMasanari, via [dominion525's Apple Silicon fork](https://github.com/dominion525/cmd-eikana). Released under the [MIT License](LICENSE), the same as upstream.
