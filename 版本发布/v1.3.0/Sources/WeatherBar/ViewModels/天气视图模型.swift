import AppKit
import Foundation
import Observation

/// 全局天气状态与业务逻辑协调器
@MainActor
@Observable
final class 天气视图模型 {
    private static let 配置存储键 = "WeatherBar.AppConfig.v1"

    var 配置: 应用配置
    var 当前天气: 天气信息?
    var 正在加载: Bool = false
    var 错误提示: String?
    var 开机自启已开启: Bool = false
    var 弹窗显示中: Bool = false

    // 城市搜索状态
    var 搜索关键词: String = ""
    var 搜索结果: [城市信息] = []
    var 正在搜索城市: Bool = false
    var 搜索错误: String?

    private let 定位工具 = 定位服务()
    private var 自动刷新任务: Task<Void, Never>?
    private var 当前刷新任务: Task<Void, Never>?
    private var 唤醒监听: NSObjectProtocol?
    private var 刷新代次: Int = 0

    init() {
        self.配置 = Self.加载配置()
        self.开机自启已开启 = 开机自启服务.是否已开启
        启动自动刷新循环()
        注册唤醒刷新()
        触发刷新()
    }

    /// 每次点开菜单栏弹窗时，如数据过旧（>3分钟）或暂无数据，后台立即更新一次
    func 弹窗已打开() {
        guard !正在加载 else { return }
        guard let 天气 = 当前天气 else {
            触发刷新()
            return
        }
        if Date().timeIntervalSince(天气.更新时间) > 180 {
            触发刷新()
        }
    }

    /// 根据当前配置生成对应的数据源实例
    private var 当前数据源实例: any 天气数据源协议 {
        switch 配置.当前数据源 {
        case .openMeteo:
            return OpenMeteo数据源()
        case .qweather:
            return 和风天气数据源(apiKey: 配置.和风Key, apiHost: 配置.和风Host)
        }
    }

    /// 取消旧刷新并立即发起新一轮刷新（防止旧定位阻塞或覆盖手动切换）
    func 触发刷新() {
        当前刷新任务?.cancel()
        刷新代次 += 1
        let 本次代次 = 刷新代次
        当前刷新任务 = Task { [weak self] in
            await self?.执行刷新(代次: 本次代次)
        }
    }

    private func 执行刷新(代次: Int) async {
        正在加载 = true
        错误提示 = nil
        defer {
            if 代次 == 刷新代次 {
                正在加载 = false
            }
        }

        do {
            if 配置.当前定位模式 == .手动城市, let 城市 = 配置.手动城市 {
                let 最新天气 = try await 当前数据源实例.获取天气(
                    纬度: 城市.纬度,
                    经度: 城市.经度,
                    城市名: 城市.名称
                )
                guard !Task.isCancelled, 代次 == 刷新代次 else { return }
                self.当前天气 = 最新天气
                return
            }

            // 冷启动秒开优化：已有上次自动定位城市时，先用缓存坐标秒拉实况，不干等定位超时
            var 已用缓存城市: 城市信息?
            if 当前天气 == nil, let 缓存城市 = 配置.上次自动城市 {
                if let 缓存天气 = try? await 当前数据源实例.获取天气(
                    纬度: 缓存城市.纬度,
                    经度: 缓存城市.经度,
                    城市名: 缓存城市.名称
                ) {
                    guard !Task.isCancelled, 代次 == 刷新代次 else { return }
                    self.当前天气 = 缓存天气
                    已用缓存城市 = 缓存城市
                }
            }

            let 最新城市 = try await 解析自动定位城市()
            try Task.checkCancellation()

            // 若位置未发生明显移动（< ~2km）且刚拉过缓存天气，跳过重复网络请求
            if let 旧城市 = 已用缓存城市,
               abs(旧城市.纬度 - 最新城市.纬度) < 0.02,
               abs(旧城市.经度 - 最新城市.经度) < 0.02 {
                return
            }

            配置.上次自动城市 = 最新城市
            保存配置()

            let 最新天气 = try await 当前数据源实例.获取天气(
                纬度: 最新城市.纬度,
                经度: 最新城市.经度,
                城市名: 最新城市.名称
            )
            guard !Task.isCancelled, 代次 == 刷新代次 else { return }
            self.当前天气 = 最新天气
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled, 代次 == 刷新代次 else { return }
            self.错误提示 = error.localizedDescription
        }
    }

    private func 解析自动定位城市() async throws -> 城市信息 {
        let 定位 = try await 定位工具.获取当前位置()
        if let 纬度 = 定位.纬度, let 经度 = 定位.经度 {
            return 城市信息(名称: 定位.城市名称, 副标题: "", 纬度: 纬度, 经度: 经度)
        }
        let 搜索名 = 定位.城市名称.replacingOccurrences(of: "市", with: "")
        let 候选 = try await OpenMeteo数据源().搜索城市(关键词: 搜索名.isEmpty ? 定位.城市名称 : 搜索名)
        guard let 首个 = 候选.first else {
            throw 定位错误.获取失败("未能解析城市「\(定位.城市名称)」坐标")
        }
        return 首个
    }

    /// 切换回系统自动定位
    func 切回自动定位() {
        配置.当前定位模式 = .自动定位
        保存配置()
        触发刷新()
    }

    /// 选定手动城市作为兜底或指定查看
    func 选择手动城市(_ 城市: 城市信息) {
        配置.手动城市 = 城市
        配置.当前定位模式 = .手动城市
        保存配置()
        搜索结果 = []
        搜索关键词 = ""
        触发刷新()
    }

    /// 搜索城市列表
    func 执行城市搜索() async {
        let 词 = 搜索关键词.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !词.isEmpty else {
            搜索结果 = []
            搜索错误 = nil
            return
        }

        正在搜索城市 = true
        搜索错误 = nil
        defer { 正在搜索城市 = false }

        do {
            搜索结果 = try await 当前数据源实例.搜索城市(关键词: 词)
            if 搜索结果.isEmpty {
                搜索错误 = "未找到匹配城市，请尝试更完整的城市名。"
            }
        } catch {
            搜索错误 = error.localizedDescription
            搜索结果 = []
        }
    }

    /// 切换数据源并立即尝试刷新
    func 切换数据源(_ 新数据源: 数据源类型) {
        配置.当前数据源 = 新数据源
        保存配置()
        触发刷新()
    }

    /// 保存和风天气 API 设置并刷新
    func 保存和风配置(key: String, host: String) {
        配置.和风Key = key.trimmingCharacters(in: .whitespacesAndNewlines)
        配置.和风Host = host.trimmingCharacters(in: .whitespacesAndNewlines)
        保存配置()
        if 配置.当前数据源 == .qweather {
            触发刷新()
        }
    }

    /// 切换开机自启状态
    func 切换开机自启(_ 开启: Bool) {
        do {
            try 开机自启服务.设置开机自启(开启)
            开机自启已开启 = 开机自启服务.是否已开启
            错误提示 = nil
        } catch {
            开机自启已开启 = 开机自启服务.是否已开启
            错误提示 = "设置开机自启失败：\(error.localizedDescription)"
        }
    }

    // MARK: - 定时刷新与持久化

    private func 启动自动刷新循环() {
        自动刷新任务?.cancel()
        自动刷新任务 = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(10 * 60))
                guard !Task.isCancelled else { break }
                self?.触发刷新()
            }
        }
    }

    private func 注册唤醒刷新() {
        唤醒监听 = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.触发刷新()
            }
        }
    }

    private func 保存配置() {
        if let 数据 = try? JSONEncoder().encode(配置) {
            UserDefaults.standard.set(数据, forKey: Self.配置存储键)
        }
    }

    private static func 加载配置() -> 应用配置 {
        guard let 数据 = UserDefaults.standard.data(forKey: 配置存储键),
              let 解码 = try? JSONDecoder().decode(应用配置.self, from: 数据) else {
            return 应用配置()
        }
        return 解码
    }
}
