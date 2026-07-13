#!/usr/bin/env bash
# 修复 Xcode「No such module 'Capacitor'」
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8
[[ -f /etc/ssl/cert.pem ]] && export SSL_CERT_FILE=/etc/ssl/cert.pem

echo "→ pod install…"
cd "$ROOT/ios/App"
pod install

echo "→ 清理 DerivedData（Capacitor iOS）…"
rm -rf /Volumes/SSD/Xcode/DerivedData/cap-* 2>/dev/null || true
rm -rf "$HOME/Library/Developer/Xcode/DerivedData"/App-* 2>/dev/null || true

echo ""
echo "✓ 完成。请务必："
echo "  1. 退出 Xcode（⌘Q）"
echo "  2. 只打开: $ROOT/ios/App/App.xcworkspace"
echo "     运行: ./scripts/open-ios-xcode.sh"
echo "  3. Scheme 选 App，执行 Build（⌘B）"
echo ""
echo "不要打开 App.xcodeproj，否则一定会报 No such module 'Capacitor'。"
