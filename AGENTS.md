@lesson.md

# TriDog 项目规范

## 项目概览
- **三语狗输入快切 TriDog**：macOS 菜单栏工具（Swift + AppKit + Carbon.HIToolbox，单/少文件直编 `build.sh`，无需 Xcode 工程）。
- 构建命令：`SIGN_IDENTITY="Developer ID Application: Zhengxi Zhou" ./build.sh`（输出 `build/TriDog.app`）；发版后用 `~/.apple-signing/notarize-mac.sh build/TriDog.app` 公证。

## Homebrew（发版时注意）

- 自用 tap `aoyamashou/homebrew-tap` 每 6 小时按 `releases/latest` 更新版本与 sha256。发版后可立即执行 `gh workflow run update.yml -R aoyamashou/homebrew-tap`，再用 `gh run list -R aoyamashou/homebrew-tap` 确认成功。
- tag 必须是 `v<版本号>`；draft、prerelease 不会被收录。
- 资产名不能改：`TriDog-<版本>.zip`。
- 缺资产会让整个更新任务失败，连累 tap 里另外两个项目，发布时资产要齐全。发布后替换过资产要手动触发一次更新，否则 sha256 不匹配。
- 脚本只改版本与 sha256。应用名、bundle id、资产名、最低 macOS 版本、支持架构、日志/偏好设置路径（`zap`）、签名/公证状态（`caveats` 和 README）变化时要同步手改 tap；资产名变化还要改 `scripts/update.py`。
- 公开仓库 60 天无活动时 GitHub 会停用定时 workflow；发现没更新先检查，停用了就 `gh workflow enable update.yml -R aoyamashou/homebrew-tap`。

## 文档索引
- [F1–F12 按键映射 PRD](docs/prd-f-key-remap.md)
- [经验教训](lesson.md)
