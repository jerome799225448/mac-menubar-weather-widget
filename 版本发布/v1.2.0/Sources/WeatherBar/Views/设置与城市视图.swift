import SwiftUI

/// 内嵌设置与城市切换视图
struct 设置与城市视图: View {
    @Bindable var 模型: 天气视图模型
    let 返回回调: () -> Void

    @State private var 输入Key: String = ""
    @State private var 输入Host: String = ""
    @State private var 显示已保存提示: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button {
                    返回回调()
                } label: {
                    Label("返回天气", systemImage: "chevron.left")
                        .foregroundStyle(.white)
                }
                .buttonStyle(.borderless)

                Spacer()

                Text("设置与城市")
                    .font(.headline)
                    .foregroundStyle(.white)

                Spacer()
            }

            VStack(alignment: .leading, spacing: 12) {
                城市与定位区
                    .padding(12)
                    .拟真玻璃卡片(圆角: 12)

                数据源配置区
                    .padding(12)
                    .拟真玻璃卡片(圆角: 12)

                系统设置区
                    .padding(12)
                    .拟真玻璃卡片(圆角: 12)
            }
        }
        .padding(14)
        .onAppear {
            输入Key = 模型.配置.和风Key
            输入Host = 模型.配置.和风Host
        }
    }

    private var 城市与定位区: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("城市与定位")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)

            Button {
                模型.切回自动定位()
                返回回调()
            } label: {
                HStack {
                    Image(systemName: "location.fill")
                        .foregroundStyle(Color(red: 0.45, green: 0.80, blue: 1.0))
                    Text("使用系统自动定位")
                        .foregroundStyle(.white)
                    Spacer()
                    if 模型.配置.当前定位模式 == .自动定位 {
                        Image(systemName: "checkmark")
                            .foregroundStyle(Color(red: 0.45, green: 0.80, blue: 1.0))
                    }
                }
                .padding(8)
                .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)

            HStack(spacing: 6) {
                TextField("手动搜索城市（如：北京、上海）", text: $模型.搜索关键词)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit {
                        Task { await 模型.执行城市搜索() }
                    }

                Button("搜索") {
                    Task { await 模型.执行城市搜索() }
                }
                .disabled(模型.正在搜索城市)
            }

            if 模型.正在搜索城市 {
                ProgressView("搜索中...")
                    .controlSize(.small)
            }

            if let 搜索错误 = 模型.搜索错误 {
                Text(搜索错误)
                    .font(.caption)
                    .foregroundStyle(.orange)
            }

            if !模型.搜索结果.isEmpty {
                VStack(spacing: 4) {
                    ForEach(模型.搜索结果.prefix(5)) { 城市 in
                        Button {
                            模型.选择手动城市(城市)
                            返回回调()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(城市.名称)
                                        .font(.subheadline)
                                        .foregroundStyle(.white)
                                    if !城市.副标题.isEmpty {
                                        Text(城市.副标题)
                                            .font(.caption2)
                                            .foregroundStyle(.white.opacity(0.72))
                                    }
                                }
                                Spacer()
                                Image(systemName: "arrow.right.circle")
                                    .foregroundStyle(.white.opacity(0.75))
                            }
                            .padding(.vertical, 5)
                            .padding(.horizontal, 8)
                            .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var 数据源配置区: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("天气数据源")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)

            Picker("数据源", selection: Binding(
                get: { 模型.配置.当前数据源 },
                set: { 模型.切换数据源($0) }
            )) {
                ForEach(数据源类型.allCases) { 类型 in
                    Text(类型.显示名称).tag(类型)
                }
            }
            .labelsHidden()
            .pickerStyle(.radioGroup)

            if 模型.配置.当前数据源 == .qweather {
                VStack(alignment: .leading, spacing: 6) {
                    SecureField("输入和风天气 API Key", text: $输入Key)
                        .textFieldStyle(.roundedBorder)

                    TextField("API Host（默认 devapi.qweather.com）", text: $输入Host)
                        .textFieldStyle(.roundedBorder)

                    HStack {
                        Button("保存 Key 并刷新") {
                            模型.保存和风配置(key: 输入Key, host: 输入Host)
                            显示已保存提示 = true
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)

                        if 显示已保存提示 {
                            Text("已保存")
                                .font(.caption)
                                .foregroundStyle(.green)
                        }
                    }
                }
                .padding(8)
                .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 8))
            }
        }
    }

    private var 系统设置区: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("系统与刷新")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)

            Toggle("开机自动启动", isOn: Binding(
                get: { 模型.开机自启已开启 },
                set: { 模型.切换开机自启($0) }
            ))
            .foregroundStyle(.white)

            Text("后台每 10 分钟及系统唤醒时自动刷新天气，温度单位固定为摄氏度（℃）。")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.72))
        }
    }
}
