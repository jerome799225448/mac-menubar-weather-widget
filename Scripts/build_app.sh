#!/bin/zsh
set -euo pipefail

# 获取项目根目录与版本号
项目根目录="$(cd "$(dirname "$0")/.." && pwd)"
cd "$项目根目录"
版本号="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$项目根目录/Resources/Info.plist")"

构建目录="$项目根目录/build"
临时目录="$构建目录/.staging"
本机架构="$(uname -m)"

# 遵循不直接删除原则，旧构建产物移入废纸篓
回收旧路径() {
    local 目标="$1"
    if [ -e "$目标" ]; then
        local 时间戳="$(date +%Y%m%d%H%M%S)"
        local 基础名="$(basename "$目标")"
        mv "$目标" "$HOME/.Trash/${基础名}_${时间戳}_$$"
    fi
}

打包单个架构() {
    local 架构="$1"
    echo ">>> 正在编译架构：${架构} ..."
    swift build -c release --arch "$架构"

    local 二进制路径
    二进制路径="$(swift build -c release --arch "$架构" --show-bin-path)/WeatherBar"
    file "$二进制路径"

    local 架构暂存="$临时目录/${架构}"
    local 应用路径="$架构暂存/WeatherBar.app"
    local 内容路径="$应用路径/Contents"
    local 可执行路径="$内容路径/MacOS"

    mkdir -p "$可执行路径" "$内容路径/Resources"
    cp "$二进制路径" "$可执行路径/WeatherBar"
    chmod +x "$可执行路径/WeatherBar"
    cp "$项目根目录/Resources/Info.plist" "$内容路径/Info.plist"
    codesign --force --deep --sign - "$应用路径"

    # 若与本机架构一致，同步保留一份在 build/WeatherBar.app 方便本地测试
    if [ "$架构" = "$本机架构" ]; then
        回收旧路径 "$构建目录/WeatherBar.app"
        ditto "$应用路径" "$构建目录/WeatherBar.app"
    fi

    local 产物前缀="WeatherBar-v${版本号}-macOS-${架构}"
    local ZIP包="$构建目录/${产物前缀}.zip"
    local DMG包="$构建目录/${产物前缀}.dmg"
    local PKG包="$构建目录/${产物前缀}.pkg"

    回收旧路径 "$ZIP包"
    回收旧路径 "$DMG包"
    回收旧路径 "$PKG包"

    # 1. ZIP 免安装压缩包
    ditto -c -k --sequesterRsrc --keepParent "$应用路径" "$ZIP包"

    # 2. DMG 拖拽安装包
    local DMG暂存="$架构暂存/dmg_root"
    mkdir -p "$DMG暂存"
    ditto "$应用路径" "$DMG暂存/WeatherBar.app"
    ln -s /Applications "$DMG暂存/Applications"
    hdiutil create -volname "云檐天气-${架构}" -srcfolder "$DMG暂存" -ov -format UDZO "$DMG包" >/dev/null

    # 3. PKG 双击一键安装包（禁用重定位，直接安装到 /Applications/WeatherBar.app）
    local PKG暂存="$架构暂存/pkg_root"
    local 组件配置="$架构暂存/components.plist"
    mkdir -p "$PKG暂存/Applications"
    ditto "$应用路径" "$PKG暂存/Applications/WeatherBar.app"
    pkgbuild --analyze --root "$PKG暂存" "$组件配置" >/dev/null
    /usr/libexec/PlistBuddy -c "Set :0:BundleIsRelocatable false" "$组件配置"
    pkgbuild \
        --root "$PKG暂存" \
        --component-plist "$组件配置" \
        --identifier "com.shaofuming.weatherbar.pkg" \
        --version "$版本号" \
        --install-location "/" \
        "$PKG包" >/dev/null
}

回收旧路径 "$临时目录"
mkdir -p "$临时目录"

打包单个架构 "x86_64"
打包单个架构 "arm64"

回收旧路径 "$临时目录"

# 同步当前版本安装包到仓库版本发布目录
版本归档目录="$项目根目录/版本发布/v${版本号}"
mkdir -p "$版本归档目录"
cp -f "$构建目录"/WeatherBar-v"${版本号}"-macOS-* "$版本归档目录/"

echo "全部架构独立安装包已生成并归档至：$版本归档目录"
ls -lh "$版本归档目录"
