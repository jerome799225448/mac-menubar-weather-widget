import SwiftUI

/// 彩色且带轻量动态效果的天气图标，菜单栏与弹窗共用
struct 动态天气图标视图: View {
    let 图标名称: String
    var 尺寸: CGFloat = 15

    @State private var 动画激活: Bool = false

    var body: some View {
        基础彩色图标
            .font(.system(size: 尺寸, weight: .medium))
            .modifier(动态效果修饰器(图标名称: 图标名称, 激活: 动画激活))
            .id(图标名称)
            .onAppear {
                动画激活 = true
            }
    }

    @ViewBuilder
    private var 基础彩色图标: some View {
        let 配色 = 获取图标配色(图标名称)
        Image(systemName: 图标名称)
            .symbolRenderingMode(.palette)
            .foregroundStyle(配色.主色, 配色.辅色)
    }

    private func 获取图标配色(_ 名称: String) -> (主色: Color, 辅色: Color) {
        switch 名称 {
        case "sun.max.fill":
            return (.orange, .yellow)
        case "moon.stars.fill":
            return (.indigo, .yellow)
        case "cloud.sun.fill":
            // 云层带柔和钢蓝色，太阳金黄，浅色/深色菜单栏均清晰
            return (Color(red: 0.45, green: 0.58, blue: 0.72), .orange)
        case "cloud.moon.fill":
            return (Color(red: 0.45, green: 0.58, blue: 0.72), .indigo)
        case "cloud.fill", "cloud.fog.fill", "cloud.sun":
            return (Color(red: 0.48, green: 0.58, blue: 0.68), .cyan)
        case "cloud.drizzle.fill", "cloud.rain.fill", "cloud.heavyrain.fill":
            return (Color(red: 0.42, green: 0.53, blue: 0.65), .blue)
        case "cloud.bolt.rain.fill":
            return (Color(red: 0.40, green: 0.48, blue: 0.60), .yellow)
        case "cloud.snow.fill", "cloud.sleet.fill":
            return (Color(red: 0.45, green: 0.58, blue: 0.72), .cyan)
        case "sun.dust.fill":
            return (.orange, .brown)
        default:
            return (.orange, .blue)
        }
    }
}

private struct 动态效果修饰器: ViewModifier {
    let 图标名称: String
    let 激活: Bool

    func body(content: Content) -> some View {
        switch 图标名称 {
        case "sun.max.fill":
            content
                .rotationEffect(.degrees(激活 ? 360 : 0))
                .animation(.linear(duration: 18).repeatForever(autoreverses: false), value: 激活)
        case "moon.stars.fill":
            content
                .scaleEffect(激活 ? 1.08 : 0.94)
                .animation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true), value: 激活)
        case "cloud.rain.fill", "cloud.heavyrain.fill", "cloud.drizzle.fill", "cloud.snow.fill", "cloud.sleet.fill":
            content
                .offset(y: 激活 ? 1.4 : -1.0)
                .animation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true), value: 激活)
        case "cloud.bolt.rain.fill":
            content
                .scaleEffect(激活 ? 1.08 : 0.95)
                .opacity(激活 ? 1.0 : 0.78)
                .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: 激活)
        default:
            content
                .offset(x: 激活 ? 1.5 : -1.5)
                .animation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true), value: 激活)
        }
    }
}
