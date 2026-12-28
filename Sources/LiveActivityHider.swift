//
//  LiveActivityHider.swift
//  macOS 27.3+ の「システムとアプリの保護のオーバーライド」Live Activity と、
//  常駐するメニューバーアイコンを隠す。
//
//  原理は syscl/NoLive（GPL-3.0, https://github.com/syscl/NoLive）の解説を参考に、
//  コードは使わず独自に実装している。
//  1. libAccessibility の非公開 API で Live Activity をオプトアウト（APIUsageLiveActivityHiddenClients）
//  2. Control Center の trackedApplications で AXVisualSupportAgent を isAllowed=false にする
//  どちらの plist も、NSOpenPanel でユーザーが一度選んで許可する（完全ディスクアクセス不要）
//

import Cocoa
import Darwin

/// Live Activity を隠すか。既定はオフ
let hideLiveActivityKey = "hideLiveActivity"

private let universalAccessDomain = "com.apple.universalaccess" as CFString
private let displayInUseStateKey = "DisplayInUseState" as CFString
private let hiddenClientsKey = "APIUsageLiveActivityHiddenClients" as CFString
private let trackedApplicationsKey = "trackedApplications" as CFString
private let axVisualSupportID = "com.apple.accessibility.AXVisualSupportAgent"
private let statusItemVisibleKey = "NSStatusItem VisibleCC Item-0" as CFString
private let universalAccessBookmarkKey = "LiveActivityUniversalAccessBookmark"
private let controlCenterBookmarkKey = "LiveActivityControlCenterBookmark"

private typealias AXSetHiddenFn = @convention(c) (CFString, Bool) -> Bool

final class LiveActivityHider: NSObject, NSOpenSavePanelDelegate {
  static let shared = LiveActivityHider()

  private let home = NSHomeDirectory()
  private var universalAccessPath: String { home + "/Library/Preferences/com.apple.universalaccess.plist" }
  private var controlCenterDir: String {
    home + "/Library/Group Containers/group.com.apple.controlcenter/Library/Preferences"
  }
  private var controlCenterDomain: String { controlCenterDir + "/group.com.apple.controlcenter" }
  private var scopedURLs: [URL] = []
  private var started = false
  private var timer: Timer?
  private var allowedPanelPath: String?

  var isEnabled: Bool { defaults.bool(forKey: hideLiveActivityKey) }

  // MARK: 開始・切り替え

  /// 起動時に呼ぶ。有効なら監視を始める
  func startIfEnabled() {
    guard isEnabled else { return }
    activateStoredBookmarks()
    startMonitoring()
    apply()
  }

  /// メニューからの切り替え。有効にするときは必要な許可を取る
  func toggle() {
    if isEnabled {
      defaults.set(false, forKey: hideLiveActivityKey)
      stopMonitoring()
      restore()
      return
    }
    guard requestAccess() else {
      let alert = NSAlert()
      alert.messageText = text(
        zh: "未获得访问权限，无法隐藏", en: "Access not granted — cannot hide", ja: "アクセスが許可されていないため隠せません")
      alert.runModal()
      return
    }
    defaults.set(true, forKey: hideLiveActivityKey)
    startMonitoring()
    apply()
  }

  // MARK: 監視

  private func startMonitoring() {
    guard !started else { return }
    started = true
    DistributedNotificationCenter.default().addObserver(
      forName: Notification.Name("com.apple.coregraphics.eventTapAdded"), object: nil, queue: .main
    ) { [weak self] _ in self?.apply() }
    NSWorkspace.shared.notificationCenter.addObserver(
      forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main
    ) { [weak self] _ in self?.apply() }
    timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in self?.apply() }
  }

  private func stopMonitoring() {
    guard started else { return }
    started = false
    timer?.invalidate()
    timer = nil
    DistributedNotificationCenter.default().removeObserver(self)
    NSWorkspace.shared.notificationCenter.removeObserver(self)
  }

  // MARK: 適用

  private func apply() {
    guard isEnabled else { return }
    hideClients()
    hideMenuBarIcon()
  }

  /// 元に戻す：オプトアウトを外し、Control Center の項目を消してアイコンを復帰させる
  private func restore() {
    let hidden = hiddenClients()
    for id in hidden { setClientHidden(id, false) }
    if hasTrackedEntry() {
      mutateTracked(.removeIfDisallowed)
    }
    for host in [kCFPreferencesCurrentHost, kCFPreferencesAnyHost] {
      CFPreferencesSetValue(
        statusItemVisibleKey, nil, axVisualSupportID as CFString, kCFPreferencesCurrentUser, host)
      CFPreferencesSynchronize(axVisualSupportID as CFString, kCFPreferencesCurrentUser, host)
    }
    restartMenuBarAgent()
  }

  // MARK: 1. Live Activity のオプトアウト

  private lazy var setHiddenFn: AXSetHiddenFn? = {
    guard let handle = dlopen("/usr/lib/libAccessibility.dylib", RTLD_LAZY) else { return nil }
    for name in ["_AXAPIUsageSetLiveActivityHiddenForClient", "AXAPIUsageSetLiveActivityHiddenForClient"] {
      if let sym = dlsym(handle, name) { return unsafeBitCast(sym, to: AXSetHiddenFn.self) }
    }
    return nil
  }()

  private func setClientHidden(_ id: String, _ hidden: Bool) {
    if let fn = setHiddenFn { _ = fn(id as CFString, hidden) }
  }

  private func hiddenClients() -> [String] {
    CFPreferencesAppSynchronize(universalAccessDomain)
    let raw = CFPreferencesCopyValue(
      hiddenClientsKey, universalAccessDomain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    return (raw as? [String]) ?? []
  }

  /// DisplayInUseState に載っている（＝今 Live Activity を出している）クライアントの ID
  private func activeClients() -> [String] {
    CFPreferencesAppSynchronize(universalAccessDomain)
    guard
      let data = CFPreferencesCopyValue(
        displayInUseStateKey, universalAccessDomain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) as? Data,
      let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil)
        as? [String: Any],
      let entries = plist["clients"] as? [[String: Any]]
    else { return [] }
    return entries.compactMap { entry in
      guard var key = (entry["client"] as? [String: Any])?["identityKey"] as? String else { return nil }
      for prefix in ["bundle:", "path:"] where key.hasPrefix(prefix) { key.removeFirst(prefix.count) }
      return key.isEmpty ? nil : key
    }
  }

  private func hideClients() {
    guard universalAccessWritable() else { return }
    let hidden = Set(hiddenClients())
    for id in activeClients() where !hidden.contains(id) { setClientHidden(id, true) }
  }

  // MARK: 2. 常駐メニューバーアイコン（trackedApplications）

  private enum Op { case disallow, allow, removeIfDisallowed }

  private func readTracked() -> Data? {
    let domain = controlCenterDomain as CFString
    CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    return CFPreferencesCopyValue(trackedApplicationsKey, domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
      as? Data
  }

  private func writeTracked(_ data: Data) {
    let domain = controlCenterDomain as CFString
    CFPreferencesSetValue(
      trackedApplicationsKey, data as CFData, domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
  }

  private func trackedID(_ key: Any) -> String? {
    ((key as? [String: Any])?["bundle"] as? [String: Any])?["_0"] as? String
  }

  /// 配列は [キー, 値, キー, 値, ...]。AXVisualSupportAgent の位置を探す
  private func trackedIndex(_ arr: [Any]) -> Int? {
    stride(from: 0, to: arr.count - 1, by: 2).first { trackedID(arr[$0]) == axVisualSupportID }
  }

  private func hasTrackedEntry() -> Bool {
    guard let data = readTracked(),
      let arr = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [Any]
    else { return false }
    return trackedIndex(arr) != nil
  }

  /// 変更があれば書き込んで true
  @discardableResult
  private func mutateTracked(_ op: Op) -> Bool {
    var arr: [Any] = []
    if let data = readTracked(), !data.isEmpty {
      guard let parsed = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil)
        as? [Any], parsed.count % 2 == 0
      else { return false }
      arr = parsed
    }
    let idx = trackedIndex(arr)
    switch op {
    case .removeIfDisallowed:
      guard let i = idx, let v = arr[i + 1] as? [String: Any], v["isAllowed"] as? Bool == false else { return false }
      arr.removeSubrange(i...(i + 1))
    case .allow, .disallow:
      let wanted = (op == .allow)
      let keyDict: [String: Any] = ["bundle": ["_0": axVisualSupportID]]
      if let i = idx, var v = arr[i + 1] as? [String: Any] {
        if v["isAllowed"] as? Bool == wanted { return false }
        v["isAllowed"] = wanted
        arr[i + 1] = v
      } else if let i = idx {
        arr[i + 1] = ["isAllowed": wanted, "location": keyDict, "menuItemLocations": [keyDict]] as [String: Any]
      } else {
        arr.insert(contentsOf: [keyDict, ["isAllowed": wanted, "location": keyDict, "menuItemLocations": [keyDict]]] as [Any], at: 0)
      }
    }
    guard let out = try? PropertyListSerialization.data(fromPropertyList: arr, format: .binary, options: 0) else {
      return false
    }
    writeTracked(out)
    return true
  }

  private func isDisallowed() -> Bool {
    guard let data = readTracked(),
      let arr = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [Any],
      let i = trackedIndex(arr), let v = arr[i + 1] as? [String: Any]
    else { return false }
    return v["isAllowed"] as? Bool == false
  }

  private func hideMenuBarIcon() {
    guard controlCenterAccessible(), !isDisallowed() else { return }
    // MenuBarAgent は true → false の遷移で項目を外すので、一度 true にしてから false にする
    mutateTracked(.allow)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
      guard let self, self.isEnabled else { return }
      self.mutateTracked(.disallow)
    }
  }

  private func restartMenuBarAgent() {
    for app in NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.MenuBarAgent") {
      kill(app.processIdentifier, SIGTERM)
    }
  }

  // MARK: アクセス許可（NSOpenPanel + security-scoped bookmark）

  private func universalAccessWritable() -> Bool {
    let fd = open(universalAccessPath, O_RDWR)
    if fd >= 0 { close(fd); return true }
    return false
  }

  private func controlCenterAccessible() -> Bool {
    let plist = controlCenterDomain + ".plist"
    let fd = open(FileManager.default.fileExists(atPath: plist) ? plist : controlCenterDir, O_RDONLY)
    if fd >= 0 { close(fd); return true }
    return false
  }

  private func activateStoredBookmarks() {
    for key in [universalAccessBookmarkKey, controlCenterBookmarkKey] {
      guard let data = defaults.data(forKey: key) else { continue }
      var stale = false
      let url =
        (try? URL(resolvingBookmarkData: data, options: .withSecurityScope, relativeTo: nil, bookmarkDataIsStale: &stale))
        ?? (try? URL(resolvingBookmarkData: data, options: [], relativeTo: nil, bookmarkDataIsStale: &stale))
      if let url, url.startAccessingSecurityScopedResource() { scopedURLs.append(url) }
    }
  }

  private func saveBookmark(_ url: URL, key: String) {
    let data =
      (try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil))
      ?? (try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil))
    if let data { defaults.set(data, forKey: key) }
    if url.startAccessingSecurityScopedResource() { scopedURLs.append(url) }
  }

  /// 必要な 2 つの許可を揃える。どちらかが取れなければ false
  private func requestAccess() -> Bool {
    activateStoredBookmarks()
    NSApp.activate(ignoringOtherApps: true)

    if !universalAccessWritable() {
      let url = URL(fileURLWithPath: universalAccessPath)
      allowedPanelPath = url.path
      let panel = NSOpenPanel()
      panel.delegate = self
      panel.canChooseFiles = true
      panel.canChooseDirectories = false
      panel.showsHiddenFiles = true
      panel.directoryURL = url.deletingLastPathComponent()
      panel.title = text(
        zh: "允许隐藏 Live Activity", en: "Allow Hiding Live Activities", ja: "Live Activity の非表示を許可")
      panel.message = text(
        zh: "请选择 com.apple.universalaccess.plist（其他文件已置灰）。可按 ⇧⌘G 粘贴路径跳转。",
        en: "Select com.apple.universalaccess.plist (other files are dimmed). Press ⇧⌘G to paste a path.",
        ja: "com.apple.universalaccess.plist を選択してください（他のファイルは選べません）。⇧⌘G でパスを入力できます。")
      panel.prompt = text(zh: "允许访问", en: "Allow Access", ja: "アクセスを許可")
      NSPasteboard.general.clearContents()
      NSPasteboard.general.setString(universalAccessPath, forType: .string)
      if panel.runModal() == .OK, let picked = panel.url?.standardizedFileURL, picked.path == url.path {
        saveBookmark(picked, key: universalAccessBookmarkKey)
      }
      allowedPanelPath = nil
      if !universalAccessWritable() { return false }
    }

    if !controlCenterAccessible() {
      let panel = NSOpenPanel()
      panel.canChooseFiles = false
      panel.canChooseDirectories = true
      panel.showsHiddenFiles = true
      panel.directoryURL = URL(fileURLWithPath: controlCenterDir).deletingLastPathComponent()
      panel.title = text(
        zh: "允许访问控制中心偏好设置", en: "Allow Access to Control Center Preferences",
        ja: "コントロールセンターの設定へのアクセスを許可")
      panel.message = text(
        zh: "请选择 group.com.apple.controlcenter 里的 Preferences 文件夹。",
        en: "Select the Preferences folder inside group.com.apple.controlcenter.",
        ja: "group.com.apple.controlcenter 内の Preferences フォルダを選択してください。")
      panel.prompt = text(zh: "允许访问", en: "Allow Access", ja: "アクセスを許可")
      if panel.runModal() == .OK, let picked = panel.url?.standardizedFileURL {
        saveBookmark(picked, key: controlCenterBookmarkKey)
      }
      if !controlCenterAccessible() { return false }
    }
    return true
  }

  func panel(_ sender: Any, shouldEnable url: URL) -> Bool {
    guard let allowed = allowedPanelPath else { return true }
    return url.standardizedFileURL.path == allowed
  }
}
