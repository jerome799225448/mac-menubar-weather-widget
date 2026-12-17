import AppKit
import SwiftUI

/// 点击菜单栏后展开的主弹窗容器（动态大气天象背景 + macOS 26 拟真毛玻璃卡片）
struct 天气弹窗主视图: View {
    @Bindable var 模型: 天气视图模型
    @State private var 显示设置页: Bool = false

    private var 当前天象: 天象场景 {
        guard let 天气 = 模型.当前天气 else {
            return .多云夜晚
        }
        return 天象场景.解析(图标名称: 天气.图标名称, 描述: 天气.天气描述)
    }

    var body: some View {
        ZStack {
            动态天象背景视图(场景: 当前天象, 正在显示: 模型.弹窗显示中)

            Group {
                if 显示设置页 {
                    设置与城市视图(模型: 模型) {
                        显示设置页 = false
                    }
                } else {
                    天气详情视图
                }
            }
        }
        .frame(width: 360)
        .preferredColorScheme(.dark)
    }

    private var 天气详情视图: some View {
        VStack(spacing: 12) {
            顶部标题栏

            if let 错误 = 模型.错误提示 {
                错误提示条(错误文本: 错误)
            }

            if let 天气 = 模型.当前天气 {
                VStack(spacing: 12) {
                    HStack(spacing: 10) {
                        实况卡片(天气: 天气)
                        日出日落卡片视图(日出时间: 天气.日出时间, 日落时间: 天气.日落时间)
                    }
                    .fixedSize(horizontal: false, vertical: true)

                    逐小时区域(列表: 天气.逐小时预报)
                    每日预报区域(列表: 天气.每日预报)
                }
            } else if 模型.正在加载 {
                VStack(spacing: 8) {
                    ProgressView()
                    Text("正在获取天气数据...")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 44)
                .拟真玻璃卡片()
            } else {
                空状态占位
            }

            底部状态栏
        }
        .padding(14)
    }

    private var 顶部标题栏: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(模型.当前天气?.城市名称 ?? 模型.配置.手动城市?.名称 ?? "定位中...")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text(模型.配置.当前定位模式 == .自动定位 ? "自动定位" : "手动城市")
                        .font(.caption2.weight(.medium))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .foregroundStyle(.white.opacity(0.9))
                        .background(.white.opacity(0.16), in: Capsule())
                }

                if let 更新时间 = 模型.当前天气?.更新时间 {
                    Text("更新于 \(格式化时间(更新时间))")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.72))
                }
            }

            Spacer()

            Button {
                模型.触发刷新()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .foregroundStyle(.white.opacity(0.9))
                    .symbolEffect(.pulse, isActive: 模型.正在加载)
            }
            .buttonStyle(.borderless)
            .help("立即刷新天气")
            .disabled(模型.正在加载)

            Button {
                显示设置页 = true
            } label: {
                Image(systemName: "gearshape")
                    .foregroundStyle(.white.opacity(0.9))
            }
            .buttonStyle(.borderless)
            .help("切换城市与数据源设置")
        }
    }

    private func 错误提示条(错误文本: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.yellow)
                Text(错误文本)
                    .font(.caption)
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 8) {
                Button("手动选城市") {
                    显示设置页 = true
                }
                .font(.caption)
                .buttonStyle(.borderedProminent)
                .controlSize(.mini)

                if 模型.配置.当前定位模式 == .自动定位 {
                    Button("定位设置") {
                        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    .font(.caption)
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                }
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .拟真玻璃卡片(圆角: 12)
    }

    private func 实况卡片(天气: 天气信息) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                动态天气图标视图(
                    图标名称: 天气.图标名称,
                    尺寸: 26,
                    模式: .弹窗玻璃,
                    开启动画: 模型.弹窗显示中
                )

                VStack(alignment: .leading, spacing: 1) {
                    Text("\(Int(天气.当前温度.rounded()))℃")
                        .font(.system(size: 25, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)

                    Text(天气.天气描述)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white.opacity(0.84))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }

            Spacer(minLength: 2)

            Divider().overlay(.white.opacity(0.18))

            HStack(spacing: 3) {
                紧凑指标(标题: "体感温度", 数值: "\(Int(天气.体感温度.rounded()))℃")
                Divider().frame(height: 20).overlay(.white.opacity(0.16))
                紧凑指标(标题: "湿度", 数值: "\(天气.相对湿度)%")
                Divider().frame(height: 20).overlay(.white.opacity(0.16))
                紧凑指标(标题: "风速", 数值: String(format: "%.0fkm/h", 天气.风速))
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .拟真玻璃卡片()
    }

    private func 紧凑指标(标题: String, 数值: String) -> some View {
        VStack(spacing: 2) {
            Text(标题)
                .font(.system(size: 9.5))
                .foregroundStyle(.white.opacity(0.65))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(数值)
                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
    }

    private func 逐小时区域(列表: [逐小时预报项]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("逐小时天气预报", systemImage: "clock")
                .font(.caption.weight(.medium))
                .foregroundStyle(.white.opacity(0.75))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(列表) { 项 in
                        VStack(spacing: 6) {
                            Text(项.时间文本)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.white.opacity(0.82))
                            动态天气图标视图(
                                图标名称: 项.图标名称,
                                尺寸: 20,
                                模式: .弹窗玻璃,
                                开启动画: false
                            )
                            Text("\(Int(项.温度.rounded()))°")
                                .font(.callout.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                        }
                        .frame(width: 42)
                    }
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 4)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .拟真玻璃卡片()
    }

    private func 每日预报区域(列表: [每日预报项]) -> some View {
        let 全程最低 = 列表.map(\.最低温).min() ?? 0
        let 全程最高 = 列表.map(\.最高温).max() ?? 30
        let 总跨度 = max(全程最高 - 全程最低, 1)

        return VStack(alignment: .leading, spacing: 8) {
            Label("未来天气预报", systemImage: "calendar")
                .font(.caption.weight(.medium))
                .foregroundStyle(.white.opacity(0.75))

            VStack(spacing: 0) {
                ForEach(Array(列表.enumerated()), id: \.element.id) { 索引, 项 in
                    HStack(spacing: 8) {
                        Text(项.日期文本)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.white)
                            .frame(width: 40, alignment: .leading)

                        动态天气图标视图(
                            图标名称: 项.图标名称,
                            尺寸: 18,
                            模式: .弹窗玻璃,
                            开启动画: false
                        )
                        .frame(width: 24)

                        Text(项.天气描述)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.76))
                            .frame(width: 48, alignment: .leading)
                            .lineLimit(1)

                        Text("\(Int(项.最低温.rounded()))°")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.white.opacity(0.72))
                            .frame(width: 30, alignment: .trailing)

                        // Apple 天气风格温差范围条
                        温度范围条(
                            最低: 项.最低温,
                            最高: 项.最高温,
                            全局最低: 全程最低,
                            总跨度: 总跨度
                        )

                        Text("\(Int(项.最高温.rounded()))°")
                            .font(.subheadline.weight(.medium).monospacedDigit())
                            .foregroundStyle(.white)
                            .frame(width: 30, alignment: .trailing)
                    }
                    .padding(.vertical, 6)

                    if 索引 < 列表.count - 1 {
                        Divider().overlay(.white.opacity(0.14))
                    }
                }
            }
        }
        .padding(12)
        .拟真玻璃卡片()
    }

    private func 温度范围条(最低: Double, 最高: Double, 全局最低: Double, 总跨度: Double) -> some View {
        let 起点比例 = max(0, min(1, (最低 - 全局最低) / 总跨度))
        let 长度比例 = max(0.12, min(1 - 起点比例, (最高 - 最低) / 总跨度))

        return GeometryReader { 几何 in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.white.opacity(0.16))
                    .frame(height: 4)

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.35, green: 0.78, blue: 1.0),
                                Color(red: 0.98, green: 0.76, blue: 0.25)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 几何.size.width * 长度比例, height: 4)
                    .offset(x: 几何.size.width * 起点比例)
            }
            .frame(maxHeight: .infinity, alignment: .center)
        }
        .frame(height: 14)
    }

    private var 空状态占位: some View {
        VStack(spacing: 10) {
            动态天气图标视图(图标名称: "cloud.sun.fill", 尺寸: 44, 模式: .弹窗玻璃, 开启动画: true)
            Text("暂无天气数据")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))
            HStack(spacing: 8) {
                Button("重试获取") {
                    模型.触发刷新()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Button("手动选城市") {
                    显示设置页 = true
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .拟真玻璃卡片()
    }

    private var 底部状态栏: some View {
        HStack {
            Text("数据源：\(模型.配置.当前数据源.显示名称)")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.72))

            Spacer()

            Button("退出") {
                NSApplication.shared.terminate(nil)
            }
            .font(.caption)
            .buttonStyle(.borderless)
            .foregroundStyle(.white.opacity(0.8))
        }
        .padding(.horizontal, 2)
    }

    private func 格式化时间(_ 日期: Date) -> String {
        let 格式 = DateFormatter()
        格式.locale = Locale(identifier: "zh_CN")
        格式.dateFormat = "HH:mm"
        return 格式.string(from: 日期)
    }
}
