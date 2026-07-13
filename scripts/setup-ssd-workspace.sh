#!/usr/bin/env bash
# 将本仓库与 Xcode 构建缓存固定在外置 SSD，并释放内置盘空间。
set -euo pipefail

SSD_ROOT="/Volumes/SSD"
PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CANONICAL_PROJECT="$SSD_ROOT/MyProjects/my-life-os真身"
XCODE_DERIVED_SSD="$SSD_ROOT/Xcode/DerivedData"
DESKTOP_COPY="$HOME/Desktop/my-life-os真身"
DESKTOP_PARTIAL="$HOME/Desktop/my-life-os"

echo "=========================================="
echo " SSD 工作区配置"
echo "=========================================="
echo ""
echo "正式工程路径: $CANONICAL_PROJECT"
echo "当前目录:     $PROJECT_ROOT"
echo ""

if [[ ! -d "$SSD_ROOT" ]]; then
  echo "✗ 未检测到外置盘 $SSD_ROOT，请先连接 SSD。"
  exit 1
fi

if [[ "$PROJECT_ROOT" != "$CANONICAL_PROJECT" ]]; then
  echo "⚠ 当前不在标准路径下运行。"
  echo "  请在 Cursor / Xcode 中打开: $CANONICAL_PROJECT"
fi

# 1) 工程内构建缓存（可再生成，勿提交 git）
echo "→ 清理工程内 Xcode/Agent 构建缓存…"
cd "$PROJECT_ROOT"
rm -rf \
  .derived_agent_build \
  .derived_agent_codesign \
  .derived_probe \
  .derived_probe_build.log \
  .derived_probe_ios \
  .derived_probe_ios_build.log \
  mylifeos/.derivedData \
  mylifeos/.build-test \
  mylifeos/.derived_agent_build \
  mylifeos/.derived_verify \
  2>/dev/null || true

# 2) Xcode DerivedData 迁到 SSD（符号链接）
echo "→ 将 Xcode DerivedData 指向 SSD…"
mkdir -p "$XCODE_DERIVED_SSD"
DERIVED_LINK="$HOME/Library/Developer/Xcode/DerivedData"

if [[ -L "$DERIVED_LINK" ]]; then
  current="$(readlink "$DERIVED_LINK" || true)"
  if [[ "$current" == "$XCODE_DERIVED_SSD" ]]; then
    echo "  已是 SSD 链接，跳过"
  else
    rm "$DERIVED_LINK"
    ln -s "$XCODE_DERIVED_SSD" "$DERIVED_LINK"
    echo "  已更新链接 → $XCODE_DERIVED_SSD"
  fi
elif [[ -d "$DERIVED_LINK" ]]; then
  echo "  迁移内置盘 DerivedData 到 SSD（约 $(du -sh "$DERIVED_LINK" 2>/dev/null | cut -f1)）…"
  rsync -a "$DERIVED_LINK/" "$XCODE_DERIVED_SSD/"
  rm -rf "$DERIVED_LINK"
  ln -s "$XCODE_DERIVED_SSD" "$DERIVED_LINK"
  echo "  已迁移并链接"
else
  mkdir -p "$(dirname "$DERIVED_LINK")"
  ln -s "$XCODE_DERIVED_SSD" "$DERIVED_LINK"
  echo "  已创建链接"
fi

# 3) 删除桌面上的旧副本（SSD 副本更新，可释放内置盘）
if [[ "${REMOVE_DESKTOP_COPIES:-1}" == "1" ]]; then
  for old in "$DESKTOP_COPY" "$DESKTOP_PARTIAL"; do
    if [[ -e "$old" ]]; then
      echo "→ 删除内置盘旧副本: $old"
      rm -rf "$old"
    fi
  done
fi

echo ""
echo "✓ 完成"
echo ""
echo "以后请始终："
echo "  • Cursor：File → Open Folder → $CANONICAL_PROJECT"
echo "  • Xcode：打开 $CANONICAL_PROJECT/mylifeos/mylifeos.xcodeproj"
echo "  • 新项目请放在: $SSD_ROOT/MyProjects/<项目名>"
echo ""
echo "可选：在 Xcode → Settings → Locations 将 Derived Data 设为"
echo "  $XCODE_DERIVED_SSD"
echo ""
