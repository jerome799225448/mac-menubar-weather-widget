# 云檐天气 · WeatherEave

> 屏檐之上，晴雨一目了然。  
> **WeatherEave** — 零第三方依赖的原生 macOS 菜单栏实时天气工具（Swift / SwiftUI + AppKit）。

## 核心特性

- **菜单栏常驻展示**：彩色动态天气图标 + 大号实况气温 + 冷暖双色「体感温度」徽章，一眼区分真实气温与体感差异。
- **双数据源自由切换**：
  - 默认集成 **Open-Meteo**（免注册、免 API Key、开箱即用）。
  - 支持在设置中切换为 **和风天气（QWeather API v7）**（支持自定义 API Key 与专属 API Host）。
- **智能定位与手动兜底**：
  - 优先使用系统 `CoreLocation` 自动定位与中文地名解析。
  - 当台式机/无 Wi-Fi 环境定位超时或不可用时，自动降级为网络 IP 定位兜底，并支持随时手动搜索切换任意城市。
- **实时追踪天气变化**：支持后台每 10 分钟定时刷新、系统休眠唤醒自动刷新、打开弹窗按需静默刷新与手动一键刷新。
- **完整天气面板**：实时气温、体感温差、相对湿度、风速、未来 24 小时逐小时预报、未来 7 天预报（固定摄氏度 ℃，纯中文极简界面）。
- **原生轻量体验**：隐藏 Dock 图标（`LSUIElement`），支持一键开关「开机自启」（`SMAppService`）。

## 环境要求

- macOS 15.0+（已在 macOS 26.7.3 x86_64 实测通过）
- Swift 6.0+（仅需系统 `CommandLineTools`，无需安装完整 Xcode）

## 编译与打包

```bash
chmod +x Scripts/build_app.sh
./Scripts/build_app.sh
```

打包完成后会生成 `build/WeatherBar.app`，可直接拖入 `/Applications` 使用：

```bash
ditto build/WeatherBar.app /Applications/WeatherBar.app
open /Applications/WeatherBar.app
```

## 目录结构

```text
├── Package.swift                 # SwiftPM 工程配置
├── Resources/Info.plist          # 菜单栏隐藏 Dock 与定位权限配置
├── Scripts/build_app.sh          # Release 编译、组装 .app 与本地签名脚本
├── Sources/WeatherBar/
│   ├── WeatherBarApp.swift       # AppKit 状态栏宿主与弹窗入口
│   ├── Models/                   # 标准化天气与配置模型
│   ├── Services/                 # 双数据源、定位兜底、开机自启服务
│   ├── ViewModels/               # 刷新调度与持久化状态管理
│   └── Views/                    # 彩色动态图标、菜单栏标签与弹窗设置界面
└── Tests/WeatherBarTests/        # JSON 解析与天气码映射单元测试
```
