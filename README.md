# 云檐天气mac菜单栏组件（mac-menubar-weather-widget）

[English](README.en.md) | [更新总目录](更新总目录.md) | [MIT 开源协议](LICENSE)  
**贡献者 / Contributors**：[@jerome799225448](https://github.com/jerome799225448) · **Antigravity（Google DeepMind）**

> 零第三方依赖的原生 Swift macOS 菜单栏实时天气组件，采用 macOS 26 拟真毛玻璃（Liquid Glass）风格与实时动态天象背景，支持亮白屏幕高对比原生图标、实况与体感温度对比及日出日落轨迹展示。

## 界面预览

![云檐天气菜单栏主界面预览](介绍图片/项目主界面预览.jpg)

![多天象拟真毛玻璃动态效果展示](介绍图片/多天象效果展示.jpg)

---

## 核心特性

- **菜单栏高对比展示**：
  - 采用与 macOS 天气 App 一致的系统原生 SF Symbols，针对浅色/极白屏幕与深色模式自动适配高对比配色。
  - **实况气温 + 体感温度对比**：大号粗体实时气温搭配冷暖双色「体感」胶囊徽章，一眼区分真实气温与体感差异。
- **macOS 26 拟真毛玻璃与动态天象**：
  - 为晴昼、晴夜星空、多云、阴天、雾霾、微雨、大雨、雷阵雨（含云隙闪电）与降雪提供 10 种 `Canvas` 批绘制动态天象背景，关闭弹窗自动暂停零后台耗电。
  - 顶部双栏卡片（左：紧凑实况 + 体感温度/湿度/风速；右：正弦太阳日出日落轨迹），下方附带逐小时预报与未来 7 天双色温度范围条。
- **双数据源自由切换**：
  - 默认集成 **Open-Meteo**（完全免费、免注册、免 API Key、开箱即用）。
  - 支持在设置中切换为 **和风天气（QWeather API v7）**（支持填入个人 API Key 与专属 API Host）。
- **自动定位 + 手动兜底**：
  - 优先使用系统 `CoreLocation` 自动定位与中文地名解析。
  - 当台式机或无 Wi-Fi 环境定位不可用/超时时，自动降级为国内直连网络 IP 定位兜底，并支持随时手动搜索切换任意城市。
- **实时同步天气变化**：后台每 10 分钟自动静默刷新、系统休眠唤醒自动刷新、点开弹窗按需刷新及手动一键刷新。
- **完整天气弹窗**：实况温度、体感温差、相对湿度、风速、未来 24 小时逐小时预报、未来 7 天预报（固定摄氏度 ℃，纯中文极简界面）。
- **原生轻量设计**：隐藏 Dock 图标（`LSUIElement`），支持一键开关「开机自动启动」（`SMAppService`）。

---

## 环境要求与安装方式

- **系统**：macOS 15.0+（分别提供 **Apple Silicon `arm64`** 与 **Intel `x86_64`** 独立原生安装包）
- **工具链**：Swift 6.0+（仅源码编译时需要系统 `CommandLineTools`，无需安装完整 Xcode）

### 直接下载安装（推荐）

前往 [GitHub Releases](https://github.com/jerome799225448/mac-menubar-weather-widget/releases) 按你的 Mac 芯片架构（`arm64` 或 `x86_64`）选择对应安装包：
- **`.pkg` 一键安装包**：双击按引导完成即可自动安装到 `/Applications/WeatherBar.app`。
- **`.dmg` 磁盘映像**：双击打开后将 `WeatherBar.app` 拖入右侧 `Applications` 文件夹。
- **`.zip` 压缩包**：解压后将 `WeatherBar.app` 移入 `应用程序`。

> 若从网络下载后系统提示“无法验证开发者”，可执行 `xattr -cr /Applications/WeatherBar.app` 后正常打开。

---

## 本地编译与打包

进入对应版本目录（以最新 `v1.3.0` 为例）执行打包脚本：

```bash
cd 版本发布/v1.3.0
chmod +x Scripts/build_app.sh
./Scripts/build_app.sh
```

脚本会在当前版本目录下生成 `arm64` 与 `x86_64` 各自独立的 `.zip`、`.dmg` 与 `.pkg` 一键安装包，并在 `build/WeatherBar.app` 保留本机架构版本；直接安装到本地应用程序目录可执行：

```bash
ditto build/WeatherBar.app /Applications/WeatherBar.app
open /Applications/WeatherBar.app
```

---

## 仓库目录结构

```text
├── LICENSE                        # MIT 开源协议
├── README.md                      # 中文说明文档
├── README.en.md                   # 英文说明文档
├── 更新总目录.md                  # 所有版本的总更新目录索引
├── 介绍图片/                      # README 宣传与功能预览图
│   ├── 项目主界面预览.jpg
│   └── 多天象效果展示.jpg
└── 版本发布/                      # 版本归档目录（各版本独立的源码、安装包与更新日志）
    ├── v1.0.0/                    # v1.0.0 源码、安装包与更新日志
    ├── v1.1.0/                    # v1.1.0 源码、arm64/x86_64 安装包与更新日志
    ├── v1.2.0/                    # v1.2.0 源码、arm64/x86_64 安装包与更新日志
    └── v1.3.0/                    # v1.3.0 源码、arm64/x86_64 安装包与更新日志
        ├── Package.swift          # SwiftPM 工程配置
        ├── Resources/Info.plist   # 菜单栏隐藏 Dock 与定位权限配置
        ├── Scripts/build_app.sh   # Release 编译、组装 .app 与本地签名脚本
        ├── Sources/WeatherBar/    # 核心 Swift 源码
        ├── Tests/WeatherBarTests/ # 数据解析与天气码映射单元测试
        └── 更新日志.md            # 版本详细更新日志
```

---

## 版本与更新记录

所有历史版本的变更日志均归档在 [`版本发布/`](版本发布) 文件夹中，总索引请查看：[**更新总目录**](更新总目录.md)。

---

## 开源协议

本项目基于 [MIT License](LICENSE) 完全开源，欢迎自由使用、修改与分发。

## 贡献者

- **[@jerome799225448](https://github.com/jerome799225448)** — 项目发起人、需求设计与真机验收
- **Antigravity（Google DeepMind）** — 协同架构设计、Swift 原生实现与文档编写
