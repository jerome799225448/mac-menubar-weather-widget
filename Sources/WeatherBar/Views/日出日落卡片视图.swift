import SwiftUI

/// 仿 Apple 天气「日出 / 日落」太阳轨迹玻璃卡片
struct 日出日落卡片视图: View {
    let 日出时间: Date?
    let 日落时间: Date?

    private var 当前参考时间: Date { Date() }

    /// 根据当前处于昼间还是夜间，决定主标题展示“日落”还是“日出”
    private var 显示日落为主: Bool {
        guard let 日出 = 日出时间, let 日落 = 日落时间 else { return false }
        return 当前参考时间 >= 日出 && 当前参考时间 <= 日落
    }

    private var 主图标: String {
        显示日落为主 ? "sunset.fill" : "sunrise.fill"
    }

    private var 主标题: String {
        显示日落为主 ? "日落" : "日出"
    }

    private var 主时间文本: String {
        显示日落为主 ? 格式化时分(日落时间) : 格式化时分(日出时间)
    }

    private var 副时间文本: String {
        显示日落为主 ? "日出：\(格式化时分(日出时间))" : "日落：\(格式化时分(日落时间))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: 主图标)
                    .font(.caption2.weight(.semibold))
                Text(主标题)
                    .font(.caption2.weight(.semibold))
            }
            .foregroundStyle(.white.opacity(0.62))

            Text(主时间文本)
                .font(.system(size: 24, weight: .regular, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.95))

            Spacer(minLength: 2)

            太阳轨迹画布
                .frame(height: 36)

            Spacer(minLength: 2)

            Text(副时间文本)
                .font(.caption2.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.86))
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .拟真玻璃卡片()
    }

    private var 太阳轨迹画布: some View {
        Canvas { context, size in
            let 地平线Y = size.height * 0.56
            let 振幅 = size.height * 0.38

            let 日出比例 = 一天中比例(日出时间) ?? 0.29
            let 日落比例 = max(日出比例 + 0.1, 一天中比例(日落时间) ?? 0.69)
            let 当前比例 = 一天中比例(当前参考时间) ?? 0.72

            let 居中 = (日出比例 + 日落比例) * 0.5
            let 半昼 = (日落比例 - 日出比例) * 0.5

            func 计算Y(_ 比例: Double) -> CGFloat {
                let 相位 = (比例 - 居中) / 半昼 * (.pi * 0.5)
                // 余弦波：日出/日落时为0（地平线），正午为+1，午夜为-1
                return 地平线Y - CGFloat(cos(相位)) * 振幅
            }

            // 构建完整正弦曲线路径
            var 轨迹路径 = Path()
            let 步数 = 72
            for step in 0...步数 {
                let p = Double(step) / Double(步数)
                let pt = CGPoint(x: size.width * CGFloat(p), y: 计算Y(p))
                if step == 0 {
                    轨迹路径.move(to: pt)
                } else {
                    轨迹路径.addLine(to: pt)
                }
            }

            // 地平线上方轨迹：亮灰白
            context.drawLayer { layer in
                layer.clip(to: Path(CGRect(x: 0, y: 0, width: size.width, height: 地平线Y)))
                layer.stroke(
                    轨迹路径,
                    with: .color(.white.opacity(0.45)),
                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
                )
            }

            // 地平线下方轨迹：深暗透灰
            context.drawLayer { layer in
                layer.clip(to: Path(CGRect(x: 0, y: 地平线Y, width: size.width, height: size.height - 地平线Y)))
                layer.stroke(
                    轨迹路径,
                    with: .color(.black.opacity(0.38)),
                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
                )
            }

            // 细地平线
            var 地平线 = Path()
            地平线.move(to: CGPoint(x: 0, y: 地平线Y))
            地平线.addLine(to: CGPoint(x: size.width, y: 地平线Y))
            context.stroke(地平线, with: .color(.white.opacity(0.70)), lineWidth: 1.0)

            // 当前时刻太阳圆点
            let 点X = size.width * CGFloat(当前比例)
            let 点Y = 计算Y(当前比例)
            let 半径: CGFloat = 4.2

            // 柔和太阳光晕（透射在地平线上方）
            let 光晕半径: CGFloat = 18
            let 光晕 = Gradient(colors: [
                Color.white.opacity(点Y <= 地平线Y + 5 ? 0.50 : 0.25),
                .clear
            ])
            context.fill(
                Path(ellipseIn: CGRect(x: 点X - 光晕半径, y: 点Y - 光晕半径, width: 光晕半径 * 2, height: 光晕半径 * 2)),
                with: .radialGradient(光晕, center: CGPoint(x: 点X, y: 点Y), startRadius: 2, endRadius: 光晕半径)
            )

            let 圆框 = CGRect(x: 点X - 半径, y: 点Y - 半径, width: 半径 * 2, height: 半径 * 2)
            let 圆路径 = Path(ellipseIn: 圆框)

            // 地平线之上为纯白太阳，之下为暗色日落球，与图2高度一致
            context.drawLayer { layer in
                layer.clip(to: Path(CGRect(x: 0, y: 0, width: size.width, height: 地平线Y)))
                layer.fill(圆路径, with: .color(.white))
            }
            context.drawLayer { layer in
                layer.clip(to: Path(CGRect(x: 0, y: 地平线Y, width: size.width, height: size.height - 地平线Y)))
                layer.fill(圆路径, with: .color(Color(red: 0.14, green: 0.16, blue: 0.20)))
            }
            context.stroke(圆路径, with: .color(.white.opacity(0.9)), lineWidth: 0.9)
        }
    }

    private func 一天中比例(_ 日期: Date?) -> Double? {
        guard let 日期 else { return nil }
        let 组件 = Calendar.current.dateComponents([.hour, .minute], from: 日期)
        let 分钟 = Double((组件.hour ?? 0) * 60 + (组件.minute ?? 0))
        return max(0.03, min(0.97, 分钟 / 1440.0))
    }

    private func 格式化时分(_ 日期: Date?) -> String {
        guard let 日期 else { return "--:--" }
        let 格式 = DateFormatter()
        格式.locale = Locale(identifier: "zh_CN")
        格式.dateFormat = "HH:mm"
        return 格式.string(from: 日期)
    }
}
