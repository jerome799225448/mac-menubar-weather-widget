#!/bin/zsh
set -euo pipefail

# 获取项目根目录
项目根目录="$(cd "$(dirname "$0")/.." && pwd)"
cd "$项目根目录"

echo "1. 正在以 Release 模式编译 WeatherBar..."
swift build -c release

构建产物路径="$(swift build -c release --show-bin-path)/WeatherBar"
应用目录="$项目根目录/build/WeatherBar.app"
内容目录="$应用目录/Contents"
可执行目录="$内容目录/MacOS"

echo "2. 正在组装 WeatherBar.app..."
if [ -d "$应用目录" ]; then
    # 遵循不直接删除原则，旧包移入系统废纸篓
    时间戳="$(date +%Y%m%d%H%M%S)"
    mv "$应用目录" "$HOME/.Trash/WeatherBar_${时间戳}.app"
fi

mkdir -p "$可执行目录" "$内容目录/Resources"
cp "$构建产物路径" "$可执行目录/WeatherBar"
chmod +x "$可执行目录/WeatherBar"
cp "$项目根目录/Resources/Info.plist" "$内容目录/Info.plist"

echo "3. 正在进行本地 Ad-hoc 签名..."
codesign --force --deep --sign - "$应用目录"

echo "打包完成：$应用目录"
