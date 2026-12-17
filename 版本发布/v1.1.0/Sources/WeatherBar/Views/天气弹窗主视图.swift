import AppKit
import SwiftUI

/// 点击菜单栏后展开的主弹窗容器
struct 天气弹窗主视图: View {
    @Bindable var 模型: 天气视图模型
    @State private var 显示设置页: Bool = false

    var body: some View {
        Group {
            if 显示设置页 {
                设置与城市视图(模型: 模型) {
                    显示设置页 = false
                }
            } else {
                天气详情视图
            }
        }
        .frame(width: 350)
    }

    private var 天气详情视图: some View {
        VStack(spacing: 12) {
            顶部标题栏

            if let 错误 = 模型.错误提示 {
                错误提示条(错误文本: 错误)
            }

            if let 天气 = 模型.当前天气 {
                VStack(spacing: 12) {
                    实况卡片(天气: 天气)
                    逐小时区域(列表: 天气.逐小时预报)
                    每日预报区域(列表: 天气.每日预报)
                }
            } else if 模型.正在加载 {
                VStack(spacing: 8) {
                    ProgressView()
                    Text("正在获取天气数据...")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                空状态占位
            }

            Divider()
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
                        .lineLimit(1)

                    Text(模型.配置.当前定位模式 == .自动定位 ? "自动定位" : "手动城市")
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.quaternary, in: Capsule())
                        .foregroundStyle(.secondary)
                }

                if let 更新时间 = 模型.当前天气?.更新时间 {
                    Text("更新于 \(格式化时间(更新时间))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Button {
                模型.触发刷新()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .symbolEffect(.pulse, isActive: 模型.正在加载)
            }
            .buttonStyle(.borderless)
            .help("立即刷新天气")
            .disabled(模型.正在加载)

            Button {
                显示设置页 = true
            } label: {
                Image(systemName: "gearshape")
            }
            .buttonStyle(.borderless)
            .help("切换城市与数据源设置")
        }
    }

    private func 错误提示条(错误文本: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundStyle(.orange)
                Text(错误文本)
                    .font(.caption)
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
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
    }

    private func 实况卡片(天气: 天气信息) -> some View {
        VStack(spacing: 12) {
            HStack(alignment: .center) {
                HStack(spacing: 12) {
                    动态天气图标视图(图标名称: 天气.图标名称, 尺寸: 34)
                        .frame(width: 42, height: 42)

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text("\(Int(天气.当前温度.rounded()))℃")
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .monospacedDigit()

                            HStack(spacing: 3) {
                                Text("体感")
                                    .font(.caption2)
                                Text("\(Int(天气.体感温度.rounded()))℃")
                                    .font(.caption.weight(.semibold))
                                    .monospacedDigit()
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .foregroundStyle(.blue)
                            .background(.blue.opacity(0.12), in: Capsule())
                        }
                        Text(天气.天气描述)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }

            HStack(spacing: 0) {
                指标格子(标题: "体感温差", 数值: 格式化温差(实况: 天气.当前温度, 体感: 天气.体感温度))
                Divider().frame(height: 24)
                指标格子(标题: "相对湿度", 数值: "\(天气.相对湿度)%")
                Divider().frame(height: 24)
                指标格子(标题: "风速", 数值: String(format: "%.0f km/h", 天气.风速))
            }
        }
        .padding(12)
        .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 10))
    }

    private func 格式化温差(实况: Double, 体感: Double) -> String {
        let 差 = Int((体感 - 实况).rounded())
        if 差 == 0 { return "一致" }
        return 差 > 0 ? "偏高 \(差)℃" : "偏低 \(abs(差))℃"
    }

    private func 指标格子(标题: String, 数值: String) -> some View {
        VStack(spacing: 3) {
            Text(标题)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(数值)
                .font(.subheadline.weight(.medium))
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity)
    }

    private func 逐小时区域(列表: [逐小时预报项]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("逐小时预报")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(列表) { 项 in
                        VStack(spacing: 6) {
                            Text(项.时间文本)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Image(systemName: 项.图标名称)
                                .font(.callout)
                                .symbolRenderingMode(.multicolor)
                                .frame(height: 18)
                            Text("\(Int(项.温度.rounded()))°")
                                .font(.caption.weight(.medium))
                                .monospacedDigit()
                        }
                        .frame(width: 40)
                    }
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 4)
            }
            .fixedSize(horizontal: false, vertical: true)
            .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 10))
        }
    }

    private func 每日预报区域(列表: [每日预报项]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("未来预报")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)

            VStack(spacing: 0) {
                ForEach(Array(列表.enumerated()), id: \.element.id) { 索引, 项 in
                    HStack(spacing: 8) {
                        Text(项.日期文本)
                            .font(.subheadline)
                            .frame(width: 44, alignment: .leading)

                        Image(systemName: 项.图标名称)
                            .symbolRenderingMode(.multicolor)
                            .frame(width: 24)

                        Text(项.天气描述)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)

                        Spacer()

                        Text("\(Int(项.最低温.rounded()))° ~ \(Int(项.最高温.rounded()))°")
                            .font(.subheadline.monospacedDigit())
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 10)

                    if 索引 < 列表.count - 1 {
                        Divider().padding(.horizontal, 10)
                    }
                }
            }
            .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 10))
        }
    }

    private var 空状态占位: some View {
        VStack(spacing: 10) {
            Image(systemName: "cloud.sun")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("暂无天气数据")
                .font(.subheadline)
                .foregroundStyle(.secondary)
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
    }

    private var 底部状态栏: some View {
        HStack {
            Text("数据源：\(模型.配置.当前数据源.显示名称)")
                .font(.caption2)
                .foregroundStyle(.secondary)

            Spacer()

            Button("退出") {
                NSApplication.shared.terminate(nil)
            }
            .font(.caption)
            .buttonStyle(.borderless)
            .foregroundStyle(.secondary)
        }
    }

    private func 格式化时间(_ 日期: Date) -> String {
        let 格式 = DateFormatter()
        格式.locale = Locale(identifier: "zh_CN")
        格式.dateFormat = "HH:mm"
        return 格式.string(from: 日期)
    }
}
