import SwiftUI

/// 图标展示环境：决定对比度与配色方案
enum 图标环境模式 {
    /// 顶部菜单栏：随系统深浅色自动保持高对比度（亮白屏下采用深石板/深靛蓝/深金橙）
    case 菜单栏高对比
    /// 弹窗内部：适配深邃动态天象与毛玻璃背景，还原 macOS 天气 App 原生质感
    case 弹窗玻璃
}

/// 采用系统原生 SF Symbols（与 macOS 自带天气 App 一致），并针对亮白屏幕做高对比配色适配
struct 动态天气图标视图: View {
    let 图标名称: String
    var 尺寸: CGFloat = 16
    var 模式: 图标环境模式 = .弹窗玻璃
    var 开启动画: Bool = true

    @Environment(\.colorScheme) private var 色彩模式

    private var 使用亮底深色高对比: Bool {
        模式 == .菜单栏高对比 && 色彩模式 == .light
    }

    var body: some View {
        let 配色 = 获取Apple气象配色(图标名称)
        Image(systemName: 图标名称)
            .font(.system(size: 尺寸, weight: .medium))
            .symbolRenderingMode(.palette)
            .foregroundStyle(配色.主色, 配色.辅色, 配色.第三色)
            .shadow(
                color: 使用亮底深色高对比 ? .clear : .black.opacity(0.25),
                radius: 1.5,
                y: 0.5
            )
            .frame(width: 尺寸 * 1.25, height: 尺寸 * 1.15)
    }

    /// 针对不同符号的图层顺序（云/月/雨/阳）精准分配高对比色
    private func 获取Apple气象配色(_ 名称: String) -> (主色: Color, 辅色: Color, 第三色: Color) {
        if 使用亮底深色高对比 {
            // 浅色/极白屏幕菜单栏高对比配色：绝不发白，沉稳高识别度
            let 深云 = Color(red: 0.23, green: 0.30, blue: 0.40)
            let 深阳 = Color(red: 0.88, green: 0.46, blue: 0.0)
            let 深月 = Color(red: 0.14, green: 0.24, blue: 0.46)
            let 深星 = Color(red: 0.22, green: 0.38, blue: 0.68)
            let 钴蓝 = Color(red: 0.02, green: 0.45, blue: 0.86)
            let 琥珀电 = Color(red: 0.86, green: 0.50, blue: 0.0)

            switch 名称 {
            case "sun.max.fill":
                return (深阳, 深阳, 深阳)
            case "moon.stars.fill":
                // 图层1为月亮，图层2为星星
                return (深月, 深星, 深星)
            case "cloud.sun.fill", "cloud.sun":
                // 图层1为太阳，图层2为云（SF Symbol 标准顺序）
                return (深云, 深阳, 深阳)
            case "cloud.moon.fill":
                return (深云, 深月, 深星)
            case "cloud.fill":
                return (深云, 深云, 深云)
            case "cloud.fog.fill":
                return (深云, Color(red: 0.34, green: 0.42, blue: 0.52), 深云)
            case "cloud.drizzle.fill", "cloud.rain.fill", "cloud.heavyrain.fill":
                return (深云, 钴蓝, 钴蓝)
            case "cloud.bolt.rain.fill":
                return (深云, 琥珀电, 钴蓝)
            case "cloud.snow.fill", "cloud.sleet.fill":
                return (深云, 钴蓝, 钴蓝)
            case "sun.dust.fill":
                return (深阳, Color(red: 0.42, green: 0.34, blue: 0.26), 深阳)
            default:
                return (深云, 深阳, 钴蓝)
            }
        } else {
            // 弹窗深邃天象背景 / 深色菜单栏：严格还原 macOS 自带天气 App 的纯白+金阳+天蓝高对比配色
            let 纯白云 = Color.white
            let 亮金阳 = Color(red: 1.0, green: 0.82, blue: 0.18)
            let 银白月 = Color.white
            let 天蓝雨雪 = Color(red: 0.38, green: 0.80, blue: 1.0)
            let 亮黄电 = Color(red: 1.0, green: 0.85, blue: 0.24)

            switch 名称 {
            case "sun.max.fill":
                return (亮金阳, 亮金阳, 亮金阳)
            case "moon.stars.fill":
                return (银白月, Color.white.opacity(0.88), 银白月)
            case "cloud.sun.fill", "cloud.sun":
                return (纯白云, 亮金阳, 亮金阳)
            case "cloud.moon.fill":
                return (纯白云, 银白月, 银白月)
            case "cloud.fill":
                return (纯白云, 纯白云, 纯白云)
            case "cloud.fog.fill":
                return (纯白云, Color.white.opacity(0.78), 纯白云)
            case "cloud.drizzle.fill", "cloud.rain.fill", "cloud.heavyrain.fill":
                return (纯白云, 天蓝雨雪, 天蓝雨雪)
            case "cloud.bolt.rain.fill":
                return (纯白云, 亮黄电, 天蓝雨雪)
            case "cloud.snow.fill", "cloud.sleet.fill":
                return (纯白云, 天蓝雨雪, 天蓝雨雪)
            case "sun.dust.fill":
                return (亮金阳, Color.white.opacity(0.85), 亮金阳)
            default:
                return (纯白云, 亮金阳, 天蓝雨雪)
            }
        }
    }
}
