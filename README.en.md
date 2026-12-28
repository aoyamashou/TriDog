# TriDog (三语狗输入快切)

[中文](README.md) | **English** | [日本語](README.ja.md)

<img src="Resources/banner.png" alt="TriDog banner">

<img src="Resources/TriDog-promo.gif" alt="TriDog demo" width="420">

A tiny macOS menu bar app: **tap a modifier key to jump straight to a specific input method**. Made for people who type in Chinese, Japanese and English and are tired of cycling with ⌃Space.

## Features

- **Tap a modifier key to switch input methods directly**: Left ⌘, Right ⌘ and the two ⇧ keys each jump to one input method, no more cycling with ⌃Space (see the table below).
- **No more "switched to Chinese but still typing English"**: since 0.9.2, TriDog asks the focused app to switch itself, fixing this long-standing macOS problem. See **How it works**.
- **Custom mapping for F1–F12 / Home / End / PageUp / PageDown**: map these keys to any key combination (such as ⌘C or ⇧⌘4). It only triggers when the key is pressed alone (Fn allowed); with ⌘⌥⌃⇧ held, the original key passes through.
- **JIS keyboards**: the 英数 / かな keys next to the space bar can switch to any input method (since 0.10.0).
- **Hide Protection Override Live Activity**: optional on macOS 27.3+, hides the Live Activity and its persistent menu bar icon.
- Also: a warning when permissions are missing, Launch at Login, hiding the menu bar icon, and an optional diagnostic log.

| Tap | Switches to |
|---|---|
| Left ⌘ | A Chinese input method, **your choice in Settings** (default: Qingg / 清歌输入法, or the first available one if Qingg isn't installed) |
| Right ⌘ | Japanese (Romaji), **your choice in Settings** |
| Right ⇧ or Left ⇧ | English (ABC). **Choose Left ⇧ or Right ⇧ in Settings** (default: Right ⇧) |

Only a clean tap counts: press and release with nothing in between. ⌘C, ⌘-click and typing capitals with Shift never trigger a switch. Modifier-tap switching is designed for US-layout keyboards.

## Install

With Homebrew ([personal tap](https://github.com/aoyamashou/homebrew-tap)):

```bash
brew install --cask aoyamashou/tap/tridog
```

Since Homebrew 6, third-party taps require trust; installing by the full name above trusts only this item ([Tap Trust](https://docs.brew.sh/Tap-Trust)). The app is signed with a Developer ID and notarized by Apple, so it opens directly; then follow step 3 below.

Or install manually:

1. Download the latest `TriDog-x.x.x.zip` from [Releases](https://github.com/aoyamashou/TriDog/releases), unzip it, and move `TriDog.app` to Applications.
2. The app is notarized by Apple, so double-clicking is enough. If it still won't open (for example, macOS says it is "damaged"), run this in Terminal to remove the quarantine flag, then open it again:

   ```bash
   xattr -dr com.apple.quarantine /Applications/TriDog.app
   ```

3. Allow TriDog under **System Settings → Privacy & Security → Accessibility** (you are prompted on first launch). Without it, neither switching nor key mapping works. If **Permission Check** in Settings shows Input Monitoring as missing, allow that too.

Requires an Apple Silicon Mac running macOS 13 or later.

## Menu & Settings

Click the ♻ icon in the menu bar. The menu only contains:

- **⚠️ Permission warning**: if Accessibility (called System & App Protection Override from macOS 27.3) or Input Monitoring is missing, a warning and shortcuts appear at the top.
- **Settings…**: opens the settings panel, which holds everything else (below).
- **Launch at Login** (off by default): starts TriDog when you log in. Move the app to Applications first. If macOS asks for approval, TriDog opens **System Settings → General → Login Items**.
- **Hide Protection Override Live Activity** (macOS 27.3+ only, off by default): see below.
- **Hide Menu Bar Icon**: removes the icon while TriDog keeps running. To bring it back, launch TriDog again. A manual launch always shows the icon; at login TriDog tries to stay hidden, but that depends on macOS identifying the launch as a login item. To quit while hidden, end TriDog in Activity Monitor.
- **Quit**

### Settings panel

- **Keys & Permissions**: Key Mapping (F1–F12) and Permission Check.
- **Input Switching**: **Left ⌘ / Right ⌘ switches to** (any enabled input method; Right ⌘ defaults to Japanese), **Key for English (ABC)** (Left or Right ⇧), and **Refocus After Switching** (off by default; normally unnecessary since 0.9.2 — hover or click the "?" for details).
- **JIS Keyboard Only**: choose what the 英数 and かな keys switch to: **Don't Override (system default)**, ABC, Japanese, or any enabled input method. Combinations with ⌘⌃⌥⇧ are never taken over. On some external JIS keyboards (e.g. Logitech MX Mechanical in Mac mode) the カタカナ/ひらがな/ローマ字 key sends nothing. Contributed by [@hakupao](https://github.com/hakupao).
- **System**: Hide Protection Override Live Activity (same switch as in the menu).
- **Diagnostics**: **Write Diagnostic Log** (off by default) records each switch to `~/Library/Logs/TriDog.log` (only input source IDs and the frontmost app's ID, never what you type) and shows **Mark** and **Show Log in Finder** buttons.

## Hide Protection Override Live Activity (macOS 27.3+)

From macOS 27.3, apps granted System & App Protection Override show a Live Activity and leave a persistent menu bar icon. With this switch on, TriDog opts those apps out of Live Activities and sets the matching Control Center menu bar item to hidden. The first time, you pick two files in file panels (no Full Disk Access needed). Turning the switch off restores the defaults.

It relies on non-public system interfaces and may break after macOS updates. The approach follows [syscl/NoLive](https://github.com/syscl/NoLive) (GPL-3.0); TriDog's implementation is an independent rewrite and uses none of its code.

Labels follow your system language (Chinese, Japanese, or English).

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

If this layout doesn't suit you (other keys, other input methods), clone this repo and have your AI agent (e.g. Claude Code) change it. The main logic is in `Sources/main.swift` (the settings panel is in `Sources/SettingsWindow.swift`, the Live Activity hiding in `Sources/LiveActivityHider.swift`):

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

## Related projects

The authors of these two projects gave me a lot of guidance on input methods and on using Claude models. Worth a look:

- [MSIME (水杉输入法)](https://github.com/metasequoiaime/msime): an open-source, multi-platform Chinese input method for Android, iOS, macOS, Linux, Windows and HarmonyOS, sharing one Rust input engine across platforms.
- [QDuo](https://github.com/XueshiQiao/qduo): a macOS text-selection tool. Select text in any app and your custom actions (translate, polish, search, read aloud, ask AI…) pop up next to the cursor, with the result written back in place.

## Credits & License

Based on [⌘英かな (cmd-eikana)](https://github.com/iMasanari/cmd-eikana) by iMasanari, via [dominion525's Apple Silicon fork](https://github.com/dominion525/cmd-eikana). Released under the [MIT License](LICENSE), the same as upstream.

- JIS 英数 / かな customization: [@hakupao](https://github.com/hakupao) (PR #1).
- The approach for hiding Protection Override Live Activities follows [syscl/NoLive](https://github.com/syscl/NoLive) (GPL-3.0); TriDog's implementation is an independent rewrite.
