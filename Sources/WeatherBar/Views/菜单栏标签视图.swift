import SwiftUI

/// 顶部菜单栏常驻视图：彩色动态天气图标 + 实况气温 + 体感温度对比徽章
struct 菜单栏标签视图: View {
    let 模型: 天气视图模型

    var body: some View {
        HStack(spacing: 5) {
            if let 天气 = 模型.当前天气 {
                动态天气图标视图(图标名称: 天气.图标名称, 尺寸: 15)

                // 主温度：实况气温（大号加粗主色）
                Text("\(Int(天气.当前温度.rounded()))°")
                    .font(.system(size: 13.5, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary)

                // 体感温度：带「体感」中文标签与冷暖色彩徽章，与实况气温形成明确视觉区分
                体感徽章(实况: 天气.当前温度, 体感: 天气.体感温度)
            } else if 模型.正在加载 {
                动态天气图标视图(图标名称: "cloud.sun.fill", 尺寸: 15)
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
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(强调色.opacity(0.85))
            Text("\(Int(体感.rounded()))°")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(强调色)
        }
        .padding(.horizontal, 5)
        .padding(.vertical, 1.5)
        .background(强调色.opacity(0.14), in: RoundedRectangle(cornerRadius: 5))
        .overlay(
            RoundedRectangle(cornerRadius: 5)
                .stroke(强调色.opacity(0.32), lineWidth: 0.7)
        )
    }

    private func 获取体感对比色(实况: Double, 体感: Double) -> Color {
        let 差值 = 体感 - 实况
        if 差值 <= -1.5 || 体感 <= 5 {
            // 偏冷：冷青蓝色
            return Color(red: 0.08, green: 0.45, blue: 0.85)
        } else if 差值 >= 1.5 || 体感 >= 28 {
            // 偏热：暖橙红色
            return Color(red: 0.86, green: 0.34, blue: 0.10)
        } else {
            // 温和：蓝灰色
            return Color(red: 0.32, green: 0.44, blue: 0.56)
        }
    }
}
