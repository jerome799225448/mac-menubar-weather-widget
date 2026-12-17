#!/bin/zsh
set -euo pipefail

# 获取项目根目录与版本号
项目根目录="$(cd "$(dirname "$0")/.." && pwd)"
cd "$项目根目录"
版本号="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$项目根目录/Resources/Info.plist")"

echo "1. 正在以 Release 模式分别编译 x86_64 与 arm64 (Apple Silicon)..."
swift build -c release --arch x86_64
swift build -c release --arch arm64

X86产物="$(swift build -c release --arch x86_64 --show-bin-path)/WeatherBar"
ARM产物="$(swift build -c release --arch arm64 --show-bin-path)/WeatherBar"

构建目录="$项目根目录/build"
应用目录="$构建目录/WeatherBar.app"
内容目录="$应用目录/Contents"
可执行目录="$内容目录/MacOS"
临时目录="$构建目录/.staging"

# 遵循不直接删除原则，旧构建产物移入废纸篓
回收旧路径() {
    local 目标="$1"
    if [ -e "$目标" ]; then
        local 时间戳="$(date +%Y%m%d%H%M%S)"
        local 基础名="$(basename "$目标")"
        mv "$目标" "$HOME/.Trash/${基础名}_${时间戳}_$$"
    fi
}

回收旧路径 "$应用目录"
回收旧路径 "$临时目录"

echo "2. 正在使用 lipo 合成通用二进制 (Universal: x86_64 + arm64) 并组装 .app..."
mkdir -p "$可执行目录" "$内容目录/Resources" "$临时目录"
lipo -create "$X86产物" "$ARM产物" -output "$可执行目录/WeatherBar"
chmod +x "$可执行目录/WeatherBar"
cp "$项目根目录/Resources/Info.plist" "$内容目录/Info.plist"

lipo -info "$可执行目录/WeatherBar"

echo "3. 正在进行本地 Ad-hoc 签名..."
codesign --force --deep --sign - "$应用目录"

# 定义通用架构分发包名称
产物前缀="WeatherBar-v${版本号}-macOS-Universal-arm64-x86_64"
ZIP包="$构建目录/${产物前缀}.zip"
DMG包="$构建目录/${产物前缀}.dmg"
PKG包="$构建目录/${产物前缀}.pkg"

回收旧路径 "$ZIP包"
回收旧路径 "$DMG包"
回收旧路径 "$PKG包"

echo "4. 正在生成 ZIP 压缩包..."
ditto -c -k --sequesterRsrc --keepParent "$应用目录" "$ZIP包"

echo "5. 正在生成 DMG 拖拽安装包..."
DMG暂存="$临时目录/dmg_root"
mkdir -p "$DMG暂存"
ditto "$应用目录" "$DMG暂存/WeatherBar.app"
ln -s /Applications "$DMG暂存/Applications"
hdiutil create -volname "云檐天气" -srcfolder "$DMG暂存" -ov -format UDZO "$DMG包" >/dev/null

echo "6. 正在生成 PKG 双击一键安装包..."
PKG暂存="$临时目录/pkg_root"
组件配置="$临时目录/components.plist"
mkdir -p "$PKG暂存/Applications"
ditto "$应用目录" "$PKG暂存/Applications/WeatherBar.app"
pkgbuild --analyze --root "$PKG暂存" "$组件配置" >/dev/null
/usr/libexec/PlistBuddy -c "Set :0:BundleIsRelocatable false" "$组件配置"
pkgbuild \
    --root "$PKG暂存" \
    --component-plist "$组件配置" \
    --identifier "com.shaofuming.weatherbar.pkg" \
    --version "$版本号" \
    --install-location "/" \
    "$PKG包" >/dev/null

回收旧路径 "$临时目录"

echo "全部打包完成："
echo "  - 应用本体：$应用目录"
echo "  - 通用 ZIP：$ZIP包"
echo "  - 拖拽 DMG：$DMG包"
echo "  - 一键 PKG：$PKG包"
