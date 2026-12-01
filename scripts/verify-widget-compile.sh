#!/usr/bin/env bash
#
# 编译校验 widget 扩展（不动 project.yml，不影响 release 的签名链路）。
#
# 背景：1.1 为了先上 IAP，把 DeeplogWidget target 整块注释成了
# `# [1.1 disabled]`（App ID 没注册 → archive 拿不到 profile → 直接失败）。
# 副作用是 Sources/DeeplogWidget 那批源码在 CI 里**从未被编译过**——
# 而 1.2 的灵动岛与三尺寸桌面组件全在这批文件里。
#
# 这个脚本把注释还原成真配置，生成一份临时工程，只编译扩展 target。
# 模拟器 + CODE_SIGNING_ALLOWED=NO 不需要任何 provisioning profile，
# 所以不需要先去开发者后台注册 App ID 就能验证代码能不能过。
#
# 用法：Scripts/verify-widget-compile.sh
set -euo pipefail
cd "$(dirname "$0")/.."

SPEC=".widget-preview.yml"
OUT=".widget-build"

echo "==> 还原被注释的 widget target"
sed -e 's/^# \[1\.1 disabled\] //' -e 's/^# \[1\.1 disabled\]$//' project.yml > "$SPEC"

if ! grep -q '^  DeeplogWidget:' "$SPEC"; then
  echo "ERROR: 还原后没找到 DeeplogWidget target —— project.yml 的注释格式变了？"
  exit 1
fi

echo "==> 生成临时工程到 $OUT"
rm -rf "$OUT"
mkdir -p "$OUT"
xcodegen generate --spec "$SPEC" --project "$OUT" --project-root . >/dev/null

echo "==> 编译 DeeplogWidget（模拟器，不签名）"
set -o pipefail
xcodebuild build \
  -project "$OUT/Deeplog.xcodeproj" \
  -target DeeplogWidget \
  -sdk iphonesimulator \
  -configuration Debug \
  CODE_SIGNING_ALLOWED=NO \
  ONLY_ACTIVE_ARCH=NO \
  | tail -150

echo "==> widget 编译通过"
