#!/usr/bin/env bash
#
# 编译校验 widget 扩展 + 断言产物真的被打进 App（不动 project.yml，不影响 release 签名链路）。
#
# 背景：1.1 为了先上 IAP，把 DeeplogWidget target 整块注释成了
# `# [1.1 disabled]`（App ID 没注册 → archive 拿不到 profile → 直接失败）。
# 副作用是 Sources/DeeplogWidget 那批源码在 CI 里**从未被编译过**——
# 而 1.2 的灵动岛与三尺寸桌面组件全在这批文件里。
#
# 这个脚本还原注释、生成临时工程、编 App scheme（顺带编扩展），
# 最后断言 Deeplog.app/PlugIns/DeeplogWidget.appex 存在。
# 模拟器 + CODE_SIGNING_ALLOWED=NO 不需要任何 provisioning profile，
# 所以不必先去开发者后台注册 App ID 就能验证。
#
# 用法：scripts/verify-widget-compile.sh
set -euo pipefail
cd "$(dirname "$0")/.."

SPEC=".widget-preview.yml"
OUT=".widget-build"

echo "==> 还原被注释的 widget target"
python3 scripts/patch_widget_spec.py project.yml "$SPEC"

echo "==> 生成临时工程到 $OUT"
rm -rf "$OUT"
mkdir -p "$OUT"
xcodegen generate --spec "$SPEC" --project "$OUT" --project-root . >/dev/null

echo "==> 编译 App scheme（含 widget 扩展，模拟器，不签名）"
set -o pipefail
xcodebuild build \
  -project "$OUT/Deeplog.xcodeproj" \
  -scheme DeeplogApp \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "$OUT/dd" \
  CODE_SIGNING_ALLOWED=NO \
  | tail -150

APPEX="$OUT/dd/Build/Products/Debug-iphonesimulator/Deeplog.app/PlugIns/DeeplogWidget.appex"
echo "==> 断言产物：$APPEX"
if [ ! -d "$APPEX" ]; then
  echo "ERROR: 没找到 DeeplogWidget.appex —— 扩展没被嵌入 App。"
  echo "（这个断言就是为了让「假绿」不再发生：编过不等于打进去了）"
  exit 1
fi

echo "==> 扩展信息"
/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APPEX/Info.plist"
/usr/libexec/PlistBuddy -c 'Print :NSExtension:NSExtensionPointIdentifier' "$APPEX/Info.plist"
echo "==> widget 编译与嵌入校验通过"
