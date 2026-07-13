#!/usr/bin/env bash
# 修复 Xcode：Multiple commands produce '.../mylifeos.app/mylifeos'
# 原因 1：Assets.xcassets 被「文件夹同步」和「手动 Copy Bundle Resources」重复加入
# 原因 2：DerivedData 仍缓存旧的工程图（即使用户已改 project.pbxproj）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT_DIR="$ROOT/mylifeos"
PBXPROJ="$PROJECT_DIR/mylifeos.xcodeproj/project.pbxproj"

echo "=========================================="
echo " 修复 mylifeos 重复构建产物"
echo "=========================================="
echo ""

if [[ ! -f "$PBXPROJ" ]]; then
  echo "✗ 找不到 $PBXPROJ"
  exit 1
fi

# 若 Xcode 又写回了重复的 Assets 引用，自动删掉
if grep -q 'Assets\.xcassets in Resources' "$PBXPROJ" 2>/dev/null; then
  echo "→ 检测到 project.pbxproj 中重复的 Assets.xcassets，正在移除…"
  PBXPROJ="$PBXPROJ" python3 <<'PY'
from pathlib import Path
import os
import re

pbx = Path(os.environ["PBXPROJ"])
text = pbx.read_text()

# 删除 PBXBuildFile 整块（若只剩 Assets 条目）
text = re.sub(
    r"/\* Begin PBXBuildFile section \*/\n.*?/\* End PBXBuildFile section \*/\n\n",
    "",
    text,
    count=1,
    flags=re.S,
)
# 删除手动 Assets PBXFileReference
text = re.sub(
    r"\t\tB1C2D3E4F5061728394A5B6C /\* mylifeos/Assets\.xcassets \*/ = \{isa = PBXFileReference;.*?\n",
    "",
    text,
)
# 从主 Group 去掉 Assets 子项
text = re.sub(
    r"\t\t\t\tB1C2D3E4F5061728394A5B6C /\* mylifeos/Assets\.xcassets \*/,\n",
    "",
    text,
)
# 清空 Resources 里的 files
text = re.sub(
    r"(9A69472A2F9E182400FBBB7A /\* Resources \*/ = \{[^}]*files = \(\n)\s*A1B2C3D4E5F60718293A4B5C[^\n]*\n",
    r"\1",
    text,
)

pbx.write_text(text)
print("  已更新 project.pbxproj")
PY
else
  echo "→ project.pbxproj 无重复 Assets 引用（正常）"
fi

echo "→ 结束可能占用 DerivedData 的构建进程…"
pkill -9 -f 'xcodebuild' 2>/dev/null || true
pkill -9 XCBBuildService 2>/dev/null || true
pkill -9 SWBBuildService 2>/dev/null || true
sleep 1

echo "→ 删除 Xcode DerivedData（所有 mylifeos-*）…"
rm -rf "$HOME/Library/Developer/Xcode/DerivedData"/mylifeos-* 2>/dev/null || true

echo "→ 删除工程内本地构建缓存…"
rm -rf "$PROJECT_DIR/.derivedData" "$PROJECT_DIR/.build-test" 2>/dev/null || true

echo ""
echo "✓ 清理完成。请按下面步骤操作："
echo "  1. 完全退出 Xcode（⌘Q）"
echo "  2. 重新打开 mylifeos/mylifeos.xcodeproj"
echo "  3. Product → Clean Build Folder（⇧⌘K）"
echo "  4. 再 Build（⌘B）"
echo ""
echo "若在 Build Phases → Copy Bundle Resources 里仍看到 Assets.xcassets，请手动删除（只保留左侧蓝色同步文件夹即可）。"
echo ""

if [[ "${FIX_XCODE_DUPLICATE_BUILD:-}" == "1" ]]; then
  echo "→ 正在验证编译…"
  cd "$PROJECT_DIR"
  xcodebuild -project mylifeos.xcodeproj -scheme mylifeos \
    -destination 'generic/platform=iOS Simulator' build
fi
