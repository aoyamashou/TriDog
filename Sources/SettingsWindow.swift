//
//  SettingsWindow.swift
//  设置面板：メニューバーから移した設定を集約する。JIS キーボード専用の項目は「入力切り替え」の下にまとめる
//

import Carbon.HIToolbox
import Cocoa

/// 角丸の枠付きカード。中身の大きさに合わせて広がる（NSBox は中身から高さを決められないので自前で描く）
final class CardView: NSView {
  var tint: NSColor?
  override var wantsUpdateLayer: Bool { true }
  override func updateLayer() {
    guard let layer else { return }
    layer.cornerRadius = 10
    layer.borderWidth = 1
    effectiveAppearance.performAsCurrentDrawingAppearance {
      if let tint {
        layer.backgroundColor = tint.withAlphaComponent(0.12).cgColor
        layer.borderColor = tint.withAlphaComponent(0.6).cgColor
      } else {
        layer.backgroundColor = NSColor.controlBackgroundColor.cgColor
        layer.borderColor = NSColor.separatorColor.cgColor
      }
    }
  }

  func embed(_ content: NSView) {
    content.translatesAutoresizingMaskIntoConstraints = false
    addSubview(content)
    NSLayoutConstraint.activate([
      content.topAnchor.constraint(equalTo: topAnchor),
      content.bottomAnchor.constraint(equalTo: bottomAnchor),
      content.leadingAnchor.constraint(equalTo: leadingAnchor),
      content.trailingAnchor.constraint(equalTo: trailingAnchor),
    ])
  }
}

final class SettingsWindowController: NSObject, NSWindowDelegate {
  static let shared = SettingsWindowController()

  private var window: NSWindow?

  func show() {
    if window == nil { buildWindow() }
    rebuild()
    NSApp.activate(ignoringOtherApps: true)
    window?.center()
    window?.makeKeyAndOrderFront(nil)
  }

  private func buildWindow() {
    let win = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 520, height: 470),
      styleMask: [.titled, .closable], backing: .buffered, defer: false)
    win.title = text(zh: "TriDog 设置", en: "TriDog Settings", ja: "TriDog 設定")
    win.isReleasedWhenClosed = false
    win.delegate = self
    window = win
  }

  /// 内容を作り直す（入力ソースの増減や設定変更に追従するため、表示のたびに呼ぶ）
  private func rebuild() {
    guard let win = window else { return }
    let stack = NSStackView(views: pageViews())
    stack.orientation = .vertical
    stack.alignment = .leading
    stack.spacing = 18
    stack.edgeInsets = NSEdgeInsets(top: 20, left: 22, bottom: 20, right: 22)
    win.contentView = stack
    win.setContentSize(NSSize(width: pageWidth + 44, height: stack.fittingSize.height))
  }

  // MARK: 部品

  private let pageWidth: CGFloat = 480

  /// 見出し + 角丸のカード（行は細い線で区切る）+ 任意の注釈
  private func section(_ title: String, rows: [NSView], footnote: String? = nil) -> NSView {
    let heading = NSTextField(labelWithString: title.uppercased())
    heading.font = .systemFont(ofSize: 11, weight: .semibold)
    heading.textColor = .secondaryLabelColor

    var items: [NSView] = []
    for (i, row) in rows.enumerated() {
      if i > 0 {
        let line = NSBox()
        line.boxType = .separator
        items.append(line)
      }
      items.append(row)
    }
    let inner = NSStackView(views: items)
    inner.orientation = .vertical
    inner.alignment = .leading
    inner.spacing = 8
    inner.edgeInsets = NSEdgeInsets(top: 10, left: 14, bottom: 10, right: 14)
    // 分隔線は行と同じ幅にする（inner に入れた後でないと制約を有効化できない）
    for item in items where (item as? NSBox)?.boxType == .separator {
      item.widthAnchor.constraint(equalToConstant: pageWidth - 28).isActive = true
    }

    let card = CardView()
    card.wantsLayer = true
    card.embed(inner)

    var parts: [NSView] = [heading, card]
    if let footnote {
      let note = NSTextField(wrappingLabelWithString: footnote)
      note.font = .systemFont(ofSize: 11)
      note.textColor = .secondaryLabelColor
      // 本文中の @name は GitHub プロフィールへのリンクにする
      let attributed = NSMutableAttributedString(
        string: footnote, attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.secondaryLabelColor])
      if let range = footnote.range(of: "@[A-Za-z0-9-]+", options: .regularExpression) {
        let name = String(footnote[range].dropFirst())
        attributed.addAttribute(.link, value: "https://github.com/\(name)", range: NSRange(range, in: footnote))
      }
      note.allowsEditingTextAttributes = true
      note.isSelectable = true
      note.attributedStringValue = attributed
      note.preferredMaxLayoutWidth = pageWidth
      parts.append(note)
    }
    let group = NSStackView(views: parts)
    group.orientation = .vertical
    group.alignment = .leading
    group.spacing = 6
    card.widthAnchor.constraint(equalToConstant: pageWidth).isActive = true
    return group
  }

  /// 左にタイトル（と補足）、右にコントロールの 1 行
  private func row(_ title: String, detail: String? = nil, help: String? = nil, control: NSView) -> NSView {
    let titleLabel = NSTextField(labelWithString: title)
    titleLabel.font = .systemFont(ofSize: 13)
    var titleViews: [NSView] = [titleLabel]
    if let help {
      // 「?」にマウスを載せると説明をツールチップで表示する
      let q = NSButton(title: "", target: self, action: #selector(showHelp(_:)))
      q.bezelStyle = .helpButton
      q.toolTip = help
      titleViews.append(q)
    }
    let titleRow = NSStackView(views: titleViews)
    titleRow.orientation = .horizontal
    titleRow.alignment = .centerY
    titleRow.spacing = 6
    var left: [NSView] = [titleRow]
    if let detail {
      let d = NSTextField(wrappingLabelWithString: detail)
      d.font = .systemFont(ofSize: 11)
      d.textColor = .secondaryLabelColor
      d.preferredMaxLayoutWidth = 320
      left.append(d)
    }
    let leftStack = NSStackView(views: left)
    leftStack.orientation = .vertical
    leftStack.alignment = .leading
    leftStack.spacing = 2
    let spacer = NSView()
    spacer.setContentHuggingPriority(.init(1), for: .horizontal)
    let r = NSStackView(views: [leftStack, spacer, control])
    r.orientation = .horizontal
    r.alignment = .centerY
    r.spacing = 8
    r.widthAnchor.constraint(equalToConstant: pageWidth - 28).isActive = true
    return r
  }

  private func toggle(on: Bool, _ action: Selector) -> NSSwitch {
    let sw = NSSwitch()
    sw.state = on ? .on : .off
    sw.target = self
    sw.action = action
    return sw
  }

  private func button(_ title: String, _ action: Selector) -> NSButton {
    NSButton(title: title, target: self, action: action)
  }

  private func popup(
    items: [(title: String, id: String?)], selected: String?, _ action: Selector
  ) -> NSPopUpButton {
    let popup = NSPopUpButton(frame: .zero, pullsDown: false)
    for entry in items {
      let item = NSMenuItem(title: entry.title, action: nil, keyEquivalent: "")
      item.representedObject = entry.id
      popup.menu?.addItem(item)
    }
    if let i = items.firstIndex(where: { $0.id == selected }) { popup.selectItem(at: i) }
    popup.target = self
    popup.action = action
    return popup
  }

  private func warningBanner() -> NSView {
    let message: String
    if #available(macOS 27.3, *) {
      message = text(
        zh: "未获得「系统与 App 保护覆盖」（所有 App）权限，按键功能暂未生效",
        en: "System & App Protection Override (All Apps) not granted — key features are inactive",
        ja: "「システムとアプリの保護のオーバーライド」（すべてのアプリ）が未許可のため、キー機能は無効です")
    } else {
      message = text(
        zh: "未获得「辅助功能」权限，按键功能暂未生效",
        en: "Accessibility not granted — key features are inactive",
        ja: "「アクセシビリティ」が未許可のため、キー機能は無効です")
    }
    let label = NSTextField(wrappingLabelWithString: "⚠️ " + message)
    label.preferredMaxLayoutWidth = pageWidth - 28
    let buttons = NSStackView(views: [
      button(text(zh: "打开辅助功能设置…", en: "Open Accessibility Settings…", ja: "アクセシビリティ設定を開く…"), #selector(openAccessibility)),
      button(text(zh: "打开「输入监控」设置…", en: "Open Input Monitoring Settings…", ja: "「入力監視」の設定を開く…"), #selector(openInputMonitoring)),
    ])
    let inner = NSStackView(views: [label, buttons])
    inner.orientation = .vertical
    inner.alignment = .leading
    inner.spacing = 8
    inner.edgeInsets = NSEdgeInsets(top: 10, left: 14, bottom: 10, right: 14)
    let box = CardView()
    box.wantsLayer = true
    box.tint = .systemOrange
    box.embed(inner)
    box.widthAnchor.constraint(equalToConstant: pageWidth).isActive = true
    return box
  }

  // MARK: 内容

  private func pageViews() -> [NSView] {
    var v: [NSView] = []
    if eventTap == nil { v.append(warningBanner()) }

    v.append(section(
      text(zh: "按键与权限", en: "Keys & Permissions", ja: "キーと権限"),
      rows: [
        row(text(zh: "按键映射（F1–F12）", en: "Key Mapping (F1–F12)", ja: "キーマッピング（F1〜F12）"),
          control: button(text(zh: "设置…", en: "Settings…", ja: "設定…"), #selector(openKeyMapping))),
        row(text(zh: "权限检查", en: "Permission Check", ja: "権限チェック"),
          control: button(text(zh: "检查…", en: "Check…", ja: "チェック…"), #selector(openPermissionCheck))),
      ]))

    let methods = selectableInputMethods().map { (title: $0.name, id: Optional($0.id)) }
    var rightChoices = methods
    if isSelectable(japaneseID) {
      rightChoices.insert((text(zh: "日语", en: "Japanese", ja: "日本語"), japaneseID), at: 0)
    }
    v.append(section(
      text(zh: "输入切换", en: "Input Switching", ja: "入力切り替え"),
      rows: [
        row(text(zh: "左 ⌘ 切换到", en: "Left ⌘ Switches To", ja: "左 ⌘ の切り替え先"),
          control: popup(items: methods, selected: leftCommandTarget, #selector(chooseLeftCommand(_:)))),
        row(text(zh: "右 ⌘ 切换到", en: "Right ⌘ Switches To", ja: "右 ⌘ の切り替え先"),
          control: popup(items: rightChoices, selected: rightCommandTarget, #selector(chooseRightCommand(_:)))),
        row(text(zh: "切换到英文 (ABC) 的按键", en: "Key for English (ABC)", ja: "英語 (ABC) に切り替えるキー"),
          control: popup(
            items: [
              (text(zh: "左 ⇧", en: "Left ⇧", ja: "左 ⇧"), String(leftShift)),
              (text(zh: "右 ⇧", en: "Right ⇧", ja: "右 ⇧"), String(rightShift)),
            ], selected: String(abcShift), #selector(chooseShift(_:)))),
        row(
          text(zh: "切换后刷新焦点", en: "Refocus After Switching", ja: "切り替え後にフォーカスを更新"),
          help: text(
            zh: "使用 TriDog 切换输入法时，自动把输入焦点切出去再换回来一次，以修复 CJK 输入法不生效的问题。\n从 0.9.2 开始，TriDog 已更换切换输入法的底层方法，原则上不再需要打开此功能。",
            en: "When TriDog switches input methods, it moves input focus away and back once to fix CJK input methods not taking effect.\nSince 0.9.2, TriDog uses a new underlying switching method, so this should no longer be needed.",
            ja: "TriDog で入力ソースを切り替えるとき、入力フォーカスをいったん外して戻し、CJK 入力が反映されない問題を修正します。\n0.9.2 以降は切り替えの仕組みを刷新したため、原則としてこの機能は不要です。"),
          control: toggle(on: defaults.bool(forKey: refocusKey), #selector(toggleRefocus))),
      ]))

    reloadJISTargets()
    var jisChoices: [(title: String, id: String?)] = [
      (text(zh: "不接管（系统默认）", en: "Don't Override (system default)", ja: "変更しない（システムの既定）"), nil),
      (text(zh: "英文 (ABC)", en: "English (ABC)", ja: "英語 (ABC)"), abcID),
    ]
    if isSelectable(japaneseID) {
      jisChoices.append((text(zh: "日语", en: "Japanese", ja: "日本語"), japaneseID))
    }
    jisChoices += methods
    v.append(section(
      text(zh: "JIS 键盘专用设置", en: "JIS Keyboard Only", ja: "JIS キーボード専用の設定"),
      rows: [
        row(text(zh: "「英数」键切换到", en: "英数 Key Switches To", ja: "「英数」キーの切り替え先"),
          control: popup(items: jisChoices, selected: jisTargets[eisu], #selector(chooseEisu(_:)))),
        row(text(zh: "「かな」键切换到", en: "かな Key Switches To", ja: "「かな」キーの切り替え先"),
          control: popup(items: jisChoices, selected: jisTargets[kana], #selector(chooseKana(_:)))),
      ],
      footnote: text(
        zh: "仅对 JIS（日文标准配列）键盘的「英数」「かな」键生效",
        en: "Applies only to the 英数 / かな keys of a JIS (Japanese layout) keyboard",
        ja: "JIS（日本語配列）キーボードの「英数」「かな」キーにのみ適用されます")
        + "\n"
        + text(
          zh: "此功能由 @hakupao 贡献（PR #1），感谢！",
          en: "Contributed by @hakupao (PR #1) — thank you!",
          ja: "この機能は @hakupao さんによる貢献です（PR #1）。ありがとうございます！")))

    if #available(macOS 27.3, *) {
      v.append(section(
        text(zh: "系统", en: "System", ja: "システム"),
        rows: [
          row(
            text(zh: "隐藏「保护覆盖」Live Activity", en: "Hide Protection Override Live Activity", ja: "「保護のオーバーライド」Live Activity を隠す"),
            detail: text(
              zh: "同时隐藏常驻的菜单栏图标，首次开启需授权",
              en: "Also hides the persistent menu bar icon; needs a one-time grant",
              ja: "常駐するメニューバーアイコンも隠します。初回のみ許可が必要"),
            control: toggle(on: LiveActivityHider.shared.isEnabled, #selector(toggleLiveActivity)))
        ]))
    }

    var diagRows: [NSView] = [
      row(text(zh: "记录诊断日志", en: "Write Diagnostic Log", ja: "診断ログを記録"),
        control: toggle(on: defaults.bool(forKey: loggingKey), #selector(toggleLogging)))
    ]
    if defaults.bool(forKey: loggingKey) {
      let buttons = NSStackView(views: [
        button(text(zh: "标记：刚才输入异常", en: "Mark: Input Just Went Wrong", ja: "印を付ける：今、入力がおかしい"), #selector(markProblem)),
        button(text(zh: "在访达中显示日志", en: "Show Log in Finder", ja: "ログを Finder で表示"), #selector(revealLog)),
      ])
      diagRows.append(buttons)
    }
    v.append(section(text(zh: "诊断", en: "Diagnostics", ja: "診断"), rows: diagRows))

    v.append(button(text(zh: "关于 三语狗输入快切", en: "About TriDog", ja: "TriDog について"), #selector(showAbout)))
    return v
  }

  // MARK: 動作

  /// 「?」をクリックしたときも、ツールチップと同じ説明をポップオーバーで表示する
  @objc private func showHelp(_ sender: NSButton) {
    guard let message = sender.toolTip else { return }
    let label = NSTextField(wrappingLabelWithString: message)
    label.font = .systemFont(ofSize: 12)
    label.preferredMaxLayoutWidth = 280
    let content = NSView()
    label.translatesAutoresizingMaskIntoConstraints = false
    content.addSubview(label)
    NSLayoutConstraint.activate([
      label.widthAnchor.constraint(equalToConstant: 280),
      label.topAnchor.constraint(equalTo: content.topAnchor, constant: 12),
      label.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -12),
      label.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 14),
      label.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -14),
    ])
    let controller = NSViewController()
    controller.view = content
    let popover = NSPopover()
    popover.contentViewController = controller
    popover.behavior = .transient
    popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .maxY)
  }

  private func selectedID(_ sender: NSPopUpButton) -> String? {
    sender.selectedItem?.representedObject as? String
  }

  @objc private func chooseLeftCommand(_ sender: NSPopUpButton) {
    defaults.set(selectedID(sender), forKey: leftCommandTargetKey)
  }

  @objc private func chooseRightCommand(_ sender: NSPopUpButton) {
    defaults.set(selectedID(sender), forKey: rightCommandTargetKey)
  }

  @objc private func chooseShift(_ sender: NSPopUpButton) {
    if let id = selectedID(sender), let code = Int(id) { defaults.set(code, forKey: abcShiftKey) }
  }

  private func chooseJIS(_ keyCode: CGKeyCode, _ sender: NSPopUpButton) {
    defaults.set(selectedID(sender), forKey: jisTargetKey(keyCode))
    reloadJISTargets()
    log("jis targets: \(jisTargets.map { "\($0.key)=\($0.value)" }.sorted())")
  }

  @objc private func chooseEisu(_ sender: NSPopUpButton) { chooseJIS(eisu, sender) }
  @objc private func chooseKana(_ sender: NSPopUpButton) { chooseJIS(kana, sender) }

  @objc private func toggleRefocus() {
    defaults.set(!defaults.bool(forKey: refocusKey), forKey: refocusKey)
  }

  @objc private func toggleLiveActivity() {
    LiveActivityHider.shared.toggle()
    rebuild()
  }

  @objc private func toggleLogging() {
    let enabled = !defaults.bool(forKey: loggingKey)
    if enabled {
      defaults.set(true, forKey: loggingKey)
      let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
      log("=== logging on, TriDog \(v), macOS \(ProcessInfo.processInfo.operatingSystemVersionString) ===")
    } else {
      log("=== logging off ===")
      defaults.set(false, forKey: loggingKey)
    }
    rebuild()
  }

  /// 異常に気付いた瞬間に押す。直前のログと照らし合わせるための目印
  @objc private func markProblem() {
    log("!!! MARK: input wrong. current=\(currentSourceDescription()) frontmost=\(frontmostDescription())", force: true)
  }

  @objc private func revealLog() {
    NSWorkspace.shared.activateFileViewerSelecting([logURL])
  }

  @objc private func openAccessibility() {
    if let url = accessibilitySettingsURL() { NSWorkspace.shared.open(url) }
  }

  @objc private func openInputMonitoring() {
    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
      NSWorkspace.shared.open(url)
    }
  }

  @objc private func openKeyMapping() { KeyMappingWindowController.shared.show() }
  @objc private func openPermissionCheck() { PermissionWindowController.shared.show() }
  @objc private func showAbout() { menuHandler.showAbout() }
}
