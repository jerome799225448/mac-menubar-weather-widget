import SwiftUI

/// 顶部菜单栏常驻视图：写实高对比动态图标 + 实况气温 + 体感温度对比徽章
struct 菜单栏标签视图: View {
    let 模型: 天气视图模型
    @Environment(\.colorScheme) private var 色彩模式

    var body: some View {
        HStack(spacing: 5) {
            if let 天气 = 模型.当前天气 {
                动态天气图标视图(
                    图标名称: 天气.图标名称,
                    尺寸: 15.5,
                    模式: .菜单栏高对比,
                    开启动画: true
                )

                // 主温度：实况气温（高对比加粗）
                Text("\(Int(天气.当前温度.rounded()))°")
                    .font(.system(size: 13.5, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary)

                // 体感温度：带「体感」标识与高对比冷暖胶囊
                体感徽章(实况: 天气.当前温度, 体感: 天气.体感温度)
            } else if 模型.正在加载 {
                动态天气图标视图(
                    图标名称: "cloud.sun.fill",
                    尺寸: 15.5,
                    模式: .菜单栏高对比,
                    开启动画: true
                )
                Text("--°")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
            } else {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(.orange)
                Text("--°")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 4)
        .fixedSize()
    }

    private func 体感徽章(实况: Double, 体感: Double) -> some View {
        let 强调色 = 获取体感对比色(实况: 实况, 体感: 体感)
        return HStack(spacing: 2) {
            Text("体感")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(强调色.opacity(0.92))
            Text("\(Int(体感.rounded()))°")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(强调色)
        }
        .padding(.horizontal, 5)
        .padding(.vertical, 1.5)
        .background(强调色.opacity(色彩模式 == .light ? 0.16 : 0.24), in: RoundedRectangle(cornerRadius: 5))
        .overlay(
            RoundedRectangle(cornerRadius: 5)
                .stroke(强调色.opacity(色彩模式 == .light ? 0.45 : 0.55), lineWidth: 0.85)
        )
    }

    private func 获取体感对比色(实况: Double, 体感: Double) -> Color {
        let 差值 = 体感 - 实况
        let 浅底 = 色彩模式 == .light
        if 差值 <= -1.5 || 体感 <= 5 {
            return 浅底 ? Color(red: 0.04, green: 0.36, blue: 0.78) : Color(red: 0.45, green: 0.80, blue: 1.0)
        } else if 差值 >= 1.5 || 体感 >= 28 {
            return 浅底 ? Color(red: 0.80, green: 0.28, blue: 0.04) : Color(red: 1.0, green: 0.62, blue: 0.36)
        } else {
            return 浅底 ? Color(red: 0.20, green: 0.30, blue: 0.44) : Color(red: 0.78, green: 0.85, blue: 0.94)
        }
    }
}
