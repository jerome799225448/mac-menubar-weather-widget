import SwiftUI

/// 根据天气描述与图标区分写实大气场景
enum 天象场景: Equatable {
    case 晴朗白天
    case 晴朗夜晚
    case 多云白天
    case 多云夜晚
    case 阴天
    case 雾霾
    case 微雨
    case 中大雨
    case 雷阵雨
    case 降雪

    static func 解析(图标名称: String, 描述: String) -> 天象场景 {
        if 描述.contains("雷") || 图标名称 == "cloud.bolt.rain.fill" {
            return .雷阵雨
        }
        if 描述.contains("雪") || 描述.contains("冻") || 图标名称 == "cloud.snow.fill" || 图标名称 == "cloud.sleet.fill" {
            return .降雪
        }
        if 描述.contains("大雨") || 描述.contains("暴雨") || 描述.contains("阵雨") || 图标名称 == "cloud.heavyrain.fill" {
            return .中大雨
        }
        if 描述.contains("雨") || 图标名称 == "cloud.rain.fill" || 图标名称 == "cloud.drizzle.fill" {
            return .微雨
        }
        if 描述.contains("雾") || 描述.contains("霾") || 描述.contains("沙") || 图标名称 == "cloud.fog.fill" || 图标名称 == "sun.dust.fill" {
            return .雾霾
        }
        if 描述 == "阴" || 图标名称 == "cloud.fill" {
            return .阴天
        }
        if 图标名称 == "cloud.moon.fill" {
            return .多云夜晚
        }
        if 图标名称 == "cloud.sun.fill" || 描述.contains("云") {
            return .多云白天
        }
        if 图标名称 == "moon.stars.fill" {
            return .晴朗夜晚
        }
        return .晴朗白天
    }
}

/// 仿 Apple Weather / macOS 26 实时动态天象背景
struct 动态天象背景视图: View {
    let 场景: 天象场景
    let 正在显示: Bool

    // 预分配常用渐变，避免每帧重复构造 Gradient 对象
    private static let 日照渐变 = Gradient(colors: [
        Color(red: 1.0, green: 0.94, blue: 0.72).opacity(0.42),
        Color(red: 1.0, green: 0.85, blue: 0.45).opacity(0.14),
        .clear
    ])
    private static let 月晕渐变 = Gradient(colors: [
        Color(red: 0.78, green: 0.86, blue: 1.0).opacity(0.18),
        Color(red: 0.45, green: 0.62, blue: 0.92).opacity(0.06),
        .clear
    ])
    private static let 雾带渐变 = Gradient(colors: [.clear, .white.opacity(0.16), .clear])

    var body: some View {
        ZStack {
            基础天空渐变

            TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: !正在显示)) { timeline in
                let 时间 = timeline.date.timeIntervalSinceReferenceDate
                Canvas { context, size in
                    switch 场景 {
                    case .晴朗白天:
                        绘制日照光晕(context: &context, size: size, time: 时间)
                        绘制柔和流云(context: &context, size: size, time: 时间, 数量: 4, 透明度: 0.16, 速度倍率: 0.8)
                    case .晴朗夜晚:
                        绘制闪烁星空(context: &context, size: size, time: 时间, 数量: 75)
                        绘制月晕(context: &context, size: size, time: 时间)
                        绘制柔和流云(context: &context, size: size, time: 时间, 数量: 3, 透明度: 0.06, 速度倍率: 0.5)
                    case .多云白天:
                        绘制柔和流云(context: &context, size: size, time: 时间, 数量: 9, 透明度: 0.24, 速度倍率: 1.0)
                    case .多云夜晚:
                        绘制闪烁星空(context: &context, size: size, time: 时间, 数量: 40)
                        绘制柔和流云(context: &context, size: size, time: 时间, 数量: 8, 透明度: 0.14, 速度倍率: 0.9)
                    case .阴天:
                        绘制柔和流云(context: &context, size: size, time: 时间, 数量: 11, 透明度: 0.22, 速度倍率: 0.7)
                    case .雾霾:
                        绘制雾气带(context: &context, size: size, time: 时间)
                    case .微雨:
                        绘制柔和流云(context: &context, size: size, time: 时间, 数量: 7, 透明度: 0.16, 速度倍率: 0.9)
                        绘制雨幕(context: &context, size: size, time: 时间, 数量: 65, 速度基数: 520, 线宽: 1.1, 长度基数: 14, 倾斜: -0.08, 透明度: 0.34)
                    case .中大雨:
                        绘制柔和流云(context: &context, size: size, time: 时间, 数量: 8, 透明度: 0.14, 速度倍率: 1.2)
                        绘制雨幕(context: &context, size: size, time: 时间, 数量: 145, 速度基数: 820, 线宽: 1.35, 长度基数: 22, 倾斜: -0.14, 透明度: 0.45)
                    case .雷阵雨:
                        绘制闪电辉光(context: &context, size: size, time: 时间)
                        绘制柔和流云(context: &context, size: size, time: 时间, 数量: 8, 透明度: 0.16, 速度倍率: 1.4)
                        绘制雨幕(context: &context, size: size, time: 时间, 数量: 160, 速度基数: 900, 线宽: 1.4, 长度基数: 24, 倾斜: -0.18, 透明度: 0.48)
                    case .降雪:
                        绘制柔和流云(context: &context, size: size, time: 时间, 数量: 6, 透明度: 0.12, 速度倍率: 0.6)
                        绘制飘雪(context: &context, size: size, time: 时间, 数量: 75)
                    }
                }
            }
        }
    }

    private var 基础天空渐变: some View {
        let 颜色: [Color] = {
            switch 场景 {
            case .晴朗白天:
                return [
                    Color(red: 0.08, green: 0.38, blue: 0.76),
                    Color(red: 0.16, green: 0.52, blue: 0.86),
                    Color(red: 0.24, green: 0.60, blue: 0.88)
                ]
            case .晴朗夜晚:
                return [
                    Color(red: 0.04, green: 0.07, blue: 0.16),
                    Color(red: 0.07, green: 0.12, blue: 0.24),
                    Color(red: 0.10, green: 0.16, blue: 0.30)
                ]
            case .多云白天:
                return [
                    Color(red: 0.24, green: 0.42, blue: 0.62),
                    Color(red: 0.32, green: 0.48, blue: 0.64),
                    Color(red: 0.38, green: 0.50, blue: 0.62)
                ]
            case .多云夜晚:
                return [
                    Color(red: 0.07, green: 0.10, blue: 0.18),
                    Color(red: 0.12, green: 0.16, blue: 0.26),
                    Color(red: 0.16, green: 0.20, blue: 0.30)
                ]
            case .阴天:
                return [
                    Color(red: 0.26, green: 0.31, blue: 0.38),
                    Color(red: 0.33, green: 0.38, blue: 0.45),
                    Color(red: 0.38, green: 0.42, blue: 0.48)
                ]
            case .雾霾:
                return [
                    Color(red: 0.32, green: 0.36, blue: 0.40),
                    Color(red: 0.40, green: 0.43, blue: 0.46),
                    Color(red: 0.44, green: 0.46, blue: 0.48)
                ]
            case .微雨:
                return [
                    Color(red: 0.20, green: 0.30, blue: 0.38),
                    Color(red: 0.26, green: 0.36, blue: 0.44),
                    Color(red: 0.30, green: 0.39, blue: 0.47)
                ]
            case .中大雨:
                return [
                    Color(red: 0.09, green: 0.13, blue: 0.18),
                    Color(red: 0.13, green: 0.18, blue: 0.24),
                    Color(red: 0.17, green: 0.22, blue: 0.28)
                ]
            case .雷阵雨:
                return [
                    Color(red: 0.06, green: 0.08, blue: 0.14),
                    Color(red: 0.10, green: 0.12, blue: 0.20),
                    Color(red: 0.14, green: 0.16, blue: 0.25)
                ]
            case .降雪:
                return [
                    Color(red: 0.16, green: 0.24, blue: 0.36),
                    Color(red: 0.24, green: 0.33, blue: 0.46),
                    Color(red: 0.30, green: 0.39, blue: 0.52)
                ]
            }
        }()
        return LinearGradient(colors: 颜色, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    // MARK: - 各类大气粒子与光影绘制

    private func 绘制日照光晕(context: inout GraphicsContext, size: CGSize, time: Double) {
        let 呼吸 = 1.0 + sin(time * 0.7) * 0.06
        let 中心 = CGPoint(x: size.width * 0.85, y: size.height * 0.10)
        let 半径 = size.width * 0.65 * 呼吸
        context.fill(
            Path(ellipseIn: CGRect(x: 中心.x - 半径, y: 中心.y - 半径, width: 半径 * 2, height: 半径 * 2)),
            with: .radialGradient(Self.日照渐变, center: 中心, startRadius: 4, endRadius: 半径)
        )
    }

    private func 绘制月晕(context: inout GraphicsContext, size: CGSize, time: Double) {
        let 呼吸 = 1.0 + sin(time * 0.5) * 0.04
        let 中心 = CGPoint(x: size.width * 0.82, y: size.height * 0.12)
        let 半径 = size.width * 0.45 * 呼吸
        context.fill(
            Path(ellipseIn: CGRect(x: 中心.x - 半径, y: 中心.y - 半径, width: 半径 * 2, height: 半径 * 2)),
            with: .radialGradient(Self.月晕渐变, center: 中心, startRadius: 2, endRadius: 半径)
        )
    }

    private func 绘制闪烁星空(context: inout GraphicsContext, size: CGSize, time: Double, 数量: Int) {
        let 宽 = max(Int(size.width), 1)
        let 高 = max(Int(size.height * 0.75), 1)
        // 按 3 档亮度分组合并 Path，将几十次绘制降为 3 次 Draw Call
        var 暗星 = Path()
        var 中星 = Path()
        var 亮星 = Path()

        for i in 0..<数量 {
            let x = CGFloat((i * 137 + 29) % 宽)
            let y = CGFloat((i * 89 + 17) % 高)
            let 频率 = 0.8 + Double(i % 5) * 0.45
            let 相位 = Double(i) * 1.3
            let 亮度 = (sin(time * 频率 + 相位) + 1) * 0.5
            let 直径 = CGFloat(1.0 + Double(i % 3) * 0.65)
            let rect = CGRect(x: x, y: y, width: 直径, height: 直径)

            if 亮度 < 0.33 {
                暗星.addEllipse(in: rect)
            } else if 亮度 < 0.68 {
                中星.addEllipse(in: rect)
            } else {
                亮星.addEllipse(in: rect)
            }
        }
        context.fill(暗星, with: .color(.white.opacity(0.28)))
        context.fill(中星, with: .color(.white.opacity(0.56)))
        context.fill(亮星, with: .color(.white.opacity(0.88)))
    }

    private func 绘制柔和流云(
        context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        数量: Int,
        透明度: Double,
        速度倍率: Double
    ) {
        for i in 0..<数量 {
            let 速度 = (8.0 + Double(i % 4) * 4.5) * 速度倍率
            let 宽度 = size.width * (0.65 + Double(i % 3) * 0.25)
            let 高度 = 宽度 * 0.42
            let 跨度 = size.width + 宽度 * 1.3
            let 偏移 = (time * 速度 + Double(i) * 145.0).truncatingRemainder(dividingBy: 跨度)
            let x = 偏移 - 宽度 * 0.8
            let y = CGFloat((i * 67) % Int(max(size.height * 0.55, 80))) - 高度 * 0.25

            let 中心 = CGPoint(x: x + 宽度 * 0.5, y: y + 高度 * 0.5)
            let 渐变 = Gradient(colors: [
                Color.white.opacity(透明度),
                Color.white.opacity(透明度 * 0.35),
                .clear
            ])
            context.fill(
                Path(ellipseIn: CGRect(x: x, y: y, width: 宽度, height: 高度)),
                with: .radialGradient(渐变, center: 中心, startRadius: 6, endRadius: 宽度 * 0.5)
            )
        }
    }

    private func 绘制雾气带(context: inout GraphicsContext, size: CGSize, time: Double) {
        for i in 0..<7 {
            let y = size.height * (0.08 + CGFloat(i) * 0.13)
            let 飘动 = sin(time * 0.35 + Double(i) * 1.1) * 35.0
            let 高度 = 90.0 + CGFloat(i % 3) * 24.0
            let rect = CGRect(x: -60 + 飘动, y: y, width: size.width + 120, height: 高度)
            context.fill(
                Path(ellipseIn: rect),
                with: .linearGradient(Self.雾带渐变, startPoint: CGPoint(x: rect.minX, y: rect.midY), endPoint: CGPoint(x: rect.maxX, y: rect.midY))
            )
        }
    }

    private func 绘制雨幕(
        context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        数量: Int,
        速度基数: Double,
        线宽: CGFloat,
        长度基数: CGFloat,
        倾斜: CGFloat,
        透明度: Double
    ) {
        let 宽整数 = max(Int(size.width + 80), 1)
        let 高 = max(size.height, 1)
        // 按远/中/近 3 层景深合并为 3 个 Path，大幅降低 GPU Draw Call
        var 层路径 = [Path(), Path(), Path()]

        for i in 0..<数量 {
            let 层次索引 = i % 3
            let 层次 = Double(层次索引)
            let 速度 = 速度基数 * (0.75 + 层次 * 0.25) + Double((i * 19) % 120)
            let 长度 = 长度基数 * CGFloat(0.75 + 层次 * 0.3)
            let x起始 = CGFloat((i * 53 + 11) % 宽整数) - 20
            let y循环 = 高 + 长度 * 2
            let y = ((CGFloat(i * 71) + CGFloat(time * 速度)).truncatingRemainder(dividingBy: y循环)) - 长度
            let dx = 长度 * 倾斜

            层路径[层次索引].move(to: CGPoint(x: x起始, y: y))
            层路径[层次索引].addLine(to: CGPoint(x: x起始 + dx, y: y + 长度))
        }

        for 层次索引 in 0..<3 {
            let 层次 = Double(层次索引)
            let 实际透明 = 透明度 * (0.45 + 层次 * 0.28)
            context.stroke(
                层路径[层次索引],
                with: .color(.white.opacity(实际透明)),
                lineWidth: 线宽 * CGFloat(0.75 + 层次 * 0.2)
            )
        }
    }

    private func 绘制闪电辉光(context: inout GraphicsContext, size: CGSize, time: Double) {
        // 每 4.8 秒周期内出现一次自然双闪脉冲
        let 周期 = time.truncatingRemainder(dividingBy: 4.8)
        var 强度 = 0.0
        if 周期 > 0.4 && 周期 < 0.56 {
            强度 = 0.42
        } else if 周期 > 0.64 && 周期 < 0.78 {
            强度 = 0.28
        }
        guard 强度 > 0 else { return }

        let 中心 = CGPoint(x: size.width * 0.65, y: size.height * 0.16)
        let 半径 = size.width * 0.9
        let 渐变 = Gradient(colors: [
            Color(red: 0.85, green: 0.90, blue: 1.0).opacity(强度),
            Color(red: 0.55, green: 0.68, blue: 0.95).opacity(强度 * 0.35),
            .clear
        ])
        context.fill(
            Path(ellipseIn: CGRect(x: 中心.x - 半径, y: 中心.y - 半径, width: 半径 * 2, height: 半径 * 2)),
            with: .radialGradient(渐变, center: 中心, startRadius: 4, endRadius: 半径)
        )
    }

    private func 绘制飘雪(context: inout GraphicsContext, size: CGSize, time: Double, 数量: Int) {
        let 宽整数 = max(Int(size.width), 1)
        let 高 = max(size.height, 1)
        var 层路径 = [Path(), Path(), Path()]

        for i in 0..<数量 {
            let 层次索引 = i % 3
            let 层次 = Double(层次索引)
            let 速度 = 36.0 + 层次 * 24.0 + Double((i * 11) % 20)
            let x基准 = CGFloat((i * 61 + 17) % 宽整数)
            let 摆动 = CGFloat(sin(time * (1.0 + 层次 * 0.4) + Double(i)) * (8.0 + 层次 * 4.0))
            let y = ((CGFloat(i * 83) + CGFloat(time * 速度)).truncatingRemainder(dividingBy: 高 + 20)) - 10
            let 直径 = CGFloat(2.2 + 层次 * 1.4)
            层路径[层次索引].addEllipse(in: CGRect(x: x基准 + 摆动, y: y, width: 直径, height: 直径))
        }

        for 层次索引 in 0..<3 {
            context.fill(层路径[层次索引], with: .color(.white.opacity(0.42 + Double(层次索引) * 0.22)))
        }
    }
}

// MARK: - macOS 26 拟真毛玻璃（Liquid Glass）通用修饰器

extension View {
    @ViewBuilder
    func 拟真玻璃卡片(圆角: CGFloat = 14) -> some View {
        let 形状 = RoundedRectangle(cornerRadius: 圆角, style: .continuous)
        if #available(macOS 26.0, *) {
            self
                .background(Color.black.opacity(0.20), in: 形状)
                .glassEffect(.regular, in: 形状)
                .overlay(
                    形状.stroke(
                        LinearGradient(
                            colors: [.white.opacity(0.32), .white.opacity(0.08), .white.opacity(0.16)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
                )
        } else {
            self
                .background(.ultraThinMaterial, in: 形状)
                .background(Color.black.opacity(0.18), in: 形状)
                .overlay(
                    形状.stroke(
                        LinearGradient(
                            colors: [.white.opacity(0.28), .white.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.75
                    )
                )
        }
    }
}
