#!/usr/bin/env bash
# 修复 Xcode「build.db: database is locked / unable to attach DB」
# 原因：Xcode、终端、Cursor Agent 同时对同一 DerivedData 执行 xcodebuild。
# 若报错 Multiple commands produce .../mylifeos.app/mylifeos，请先运行：
#   ./scripts/fix-xcode-duplicate-mylifeos.sh
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/../mylifeos" && pwd)"
DERIVED_DATA="$HOME/Library/Developer/Xcode/DerivedData/mylifeos-floyglsnykvlzfckknlzisgwqmco"
SSD_DERIVED_DATA="/Volumes/SSD/Xcode/DerivedData"
SSD_XCODE_BUILD="/Volumes/SSD/Xcode_Build"
XC_BUILD_DATA="$SSD_XCODE_BUILD/Build/Intermediates.noindex/XCBuildData"

echo "=========================================="
echo " 修复 Xcode build.db 锁定"
echo "=========================================="
echo ""
echo "请先：在 Xcode 里停止 Build（⌘.），并关闭其它正在编译的终端/Agent。"
echo ""
if [[ "${FIX_XCODE_LOCK_NO_PROMPT:-}" != "1" ]]; then
  read -r -p "已停止其它构建？按回车继续…" _
fi

echo "→ 结束占用构建库的进程…"
pkill -9 -f 'xcodebuild' 2>/dev/null || true
pkill -9 XCBBuildService 2>/dev/null || true
pkill -9 SWBBuildService 2>/dev/null || true
sleep 2

if [[ -d "$XC_BUILD_DATA" ]]; then
  echo "→ 删除 SSD 自定义构建目录中的 XCBuildData（解除 build.db 锁）"
  echo "  $XC_BUILD_DATA"
  rm -rf "$XC_BUILD_DATA"
fi

if [[ -d "$DERIVED_DATA" ]]; then
  echo "→ 删除项目 DerivedData 缓存"
  echo "  $DERIVED_DATA"
  rm -rf "$DERIVED_DATA"
fi

if [[ -d "$SSD_DERIVED_DATA" ]]; then
  echo "→ 清理 SSD DerivedData 中的 mylifeos-* 缓存"
  rm -rf "$SSD_DERIVED_DATA"/mylifeos-* 2>/dev/null || true
fi

echo ""
echo "✓ 构建锁已清理。"
echo "  接下来请只选一种方式构建："
echo "  - 在 Xcode 里按 ⌘B，或"
echo "  - 在终端运行 xcodebuild（不要两边同时 Build）"
echo ""
echo "  终端构建请统一使用："
echo "  cd \"$PROJECT_DIR\""
echo "  xcodebuild -scheme mylifeos -derivedDataPath /Volumes/SSD/Xcode/DerivedData -destination 'generic/platform=iOS Simulator' build"

echo ""
echo "✓ 完成。接下来请只在 Xcode 里 Build，或只在终端 Build，不要两边同时。"
