# mac-menubar-weather-widget（云檐天气mac菜单栏组件）

[简体中文](README.md) | [Changelog Index](更新总目录.md) | [MIT License](LICENSE)  
**Contributors**: [@jerome799225448](https://github.com/jerome799225448) · **Antigravity (Google DeepMind)**

> A zero-dependency native Swift macOS menu bar weather widget crafted in macOS 26 Liquid Glass style with dynamic sky backgrounds, high-contrast native SF Symbols, actual vs. feels-like temperature comparison, and sunrise/sunset arc cards.

## Screenshots

![Main Menu Bar & Popover Preview](介绍图片/项目主界面预览.jpg)

![Dynamic Atmospheric Liquid Glass Showcase](介绍图片/多天象效果展示.jpg)

---

## Key Features

- **High-Contrast Menu Bar Display**:
  - Uses native SF Symbols consistent with Apple Weather, tuned with high-contrast colors for bright/white displays and dark mode alike.
  - **Actual vs. Feels-Like Contrast**: Bold actual temperature paired with a color-coded "体感 (Feels-Like)" badge so you can distinguish them at a glance.
- **macOS 26 Liquid Glass & Dynamic Sky Engine**:
  - 10 batched `Canvas` atmospheric animations (clear day, starry night, clouds, overcast, fog, drizzle, heavy rain, thunderstorm lightning, snow) that automatically pause when the popover closes.
  - Split top cards (compact current metrics on the left, sinusoidal sunrise/sunset trajectory on the right) plus hourly forecast and 7-day temperature range bars.
- **Dual Weather Data Sources**:
  - **Open-Meteo** by default (free, zero registration, no API key required).
  - Optional **QWeather (和风天气 API v7)** support with configurable API Key and custom API Host.
- **Smart Location with Automatic Fallback**:
  - Uses `CoreLocation` with reverse geocoding first.
  - Automatically falls back to IP-based city detection when hardware Wi-Fi location is unavailable or times out, plus manual city search fallback anytime.
- **Real-Time Weather Sync**: Automatic background refresh every 10 minutes, automatic refresh on system wake, on-demand refresh when opening the popover, and manual refresh button.
- **Detailed Popover Panel**: Current temperature, feels-like difference, relative humidity, wind speed, 24-hour hourly forecast, and 7-day forecast.
- **Lightweight & Native**: Runs strictly in the menu bar (`LSUIElement = true`) with one-click Launch at Login (`SMAppService`).

---

## Requirements & Installation

- **OS**: macOS 15.0+ (separate native builds for **Apple Silicon `arm64`** and **Intel `x86_64`**)
- **Toolchain**: Swift 6.0+ (required only when building from source; `CommandLineTools` is sufficient, full Xcode is not required)

### Pre-built Installers (Recommended)

Download the build matching your Mac architecture (`arm64` or `x86_64`) from [GitHub Releases](https://github.com/jerome799225448/mac-menubar-weather-widget/releases):
- **`.pkg` One-Click Installer**: Double-click to automatically install into `/Applications/WeatherBar.app`.
- **`.dmg` Disk Image**: Open and drag `WeatherBar.app` into `Applications`.
- **`.zip` Archive**: Extract and move `WeatherBar.app` to `/Applications`.

> If macOS Gatekeeper warns about an unverified developer after downloading, run `xattr -cr /Applications/WeatherBar.app` to allow opening.

---

## Build & Package from Source

Enter the target version directory (e.g., `v1.3.0`) and run the build script:

```bash
cd 版本发布/v1.3.0
chmod +x Scripts/build_app.sh
./Scripts/build_app.sh
```

This generates separate `arm64` and `x86_64` `.zip`, `.dmg`, and `.pkg` installers inside that version directory, plus `build/WeatherBar.app` for your host architecture. To install locally:

```bash
ditto build/WeatherBar.app /Applications/WeatherBar.app
open /Applications/WeatherBar.app
```

---

## Repository Structure

```text
├── LICENSE                        # MIT License
├── README.md                      # Chinese README
├── README.en.md                   # English README
├── 更新总目录.md                  # Master changelog index
├── 介绍图片/                      # README showcase & preview images
│   ├── 项目主界面预览.jpg
│   └── 多天象效果展示.jpg
└── 版本发布/                      # Versioned release archive (source, installers & notes per version)
    ├── v1.0.0/                    # v1.0.0 source, installer & release notes
    ├── v1.1.0/                    # v1.1.0 source, arm64/x86_64 installers & release notes
    ├── v1.2.0/                    # v1.2.0 source, arm64/x86_64 installers & release notes
    └── v1.3.0/                    # v1.3.0 source, arm64/x86_64 installers & release notes
        ├── Package.swift          # SwiftPM manifest
        ├── Resources/Info.plist   # Bundle & location permission metadata
        ├── Scripts/build_app.sh   # Release build, .app bundle & ad-hoc codesign script
        ├── Sources/WeatherBar/    # Swift source code
        ├── Tests/WeatherBarTests/ # Unit tests
        └── 更新日志.md            # Version release notes
```

---

## Releases & Changelog

Versioned release notes are stored under [`版本发布/`](版本发布). See [**更新总目录**](更新总目录.md) for the full version index.

---

## License

This project is fully open-sourced under the [MIT License](LICENSE).

## Contributors

- **[@jerome799225448](https://github.com/jerome799225448)** — Creator, Product Direction & Verification
- **Antigravity (Google DeepMind)** — Co-author, Native Swift Architecture & Implementation
