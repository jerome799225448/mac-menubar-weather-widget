import Foundation

/// 天气数据拉取与城市搜索通用协议
protocol 天气数据源协议: Sendable {
    func 获取天气(纬度: Double, 经度: Double, 城市名: String) async throws -> 天气信息
    func 搜索城市(关键词: String) async throws -> [城市信息]
}

/// 天气服务错误定义
enum 天气服务错误: LocalizedError {
    case 地址无效
    case 缺少ApiKey
    case 网络请求失败(Int)
    case 接口返回异常(String)
    case 数据解析失败

    var errorDescription: String? {
        switch self {
        case .地址无效:
            return "请求地址格式无效，请检查设置中的服务器地址。"
        case .缺少ApiKey:
            return "请先在设置中填写和风天气 API Key，或切换回免 Key 的 Open-Meteo。"
        case .网络请求失败(let 状态码):
            return "天气服务响应异常（HTTP \(状态码)），请稍后重试。"
        case .接口返回异常(let 说明):
            return "天气接口错误：\(说明)"
        case .数据解析失败:
            return "天气数据格式解析失败，请稍后重试。"
        }
    }
}

/// 线程安全的共享日期格式化器缓存（避免高频新建 DateFormatter 带来的高昂 CPU 与内存开销）
private final class 共享日期格式器: @unchecked Sendable {
    static let 实例 = 共享日期格式器()

    private let 锁 = NSLock()
    private let posix区域 = Locale(identifier: "en_US_POSIX")
    private let 中文区域 = Locale(identifier: "zh_CN")

    private lazy var 年月日解析器 = 创建格式器("yyyy-MM-dd", locale: posix区域)
    private lazy var iso本地时间解析器 = 创建格式器("yyyy-MM-dd'T'HH:mm", locale: posix区域)
    private lazy var 日期空格时分解析器 = 创建格式器("yyyy-MM-dd HH:mm", locale: posix区域)
    private lazy var 时分格式化器 = 创建格式器("HH:mm", locale: 中文区域)
    private lazy var 星期格式化器 = 创建格式器("EEE", locale: 中文区域)

    private func 创建格式器(_ 格式: String, locale: Locale) -> DateFormatter {
        let df = DateFormatter()
        df.locale = locale
        df.dateFormat = 格式
        return df
    }

    func 解析年月日(_ 字符串: String) -> Date? {
        锁.withLock { 年月日解析器.date(from: 字符串) }
    }

    func 解析ISO本地时间(_ 字符串: String) -> Date? {
        锁.withLock { iso本地时间解析器.date(from: 字符串) }
    }

    func 解析日期时分(_ 字符串: String) -> Date? {
        锁.withLock { 日期空格时分解析器.date(from: 字符串) }
    }

    func 格式化时分(_ 日期: Date) -> String {
        锁.withLock { 时分格式化器.string(from: 日期) }
    }

    func 格式化星期(_ 日期: Date) -> String {
        锁.withLock { 星期格式化器.string(from: 日期) }
    }
}

/// 共享轻量化网络会话与日期格式化工具
enum 天气工具 {
    /// 专用轻量 URLSession，限制缓存占用并缩短资源超时
    static let 网络会话: URLSession = {
        let 配置 = URLSessionConfiguration.default
        配置.timeoutIntervalForRequest = 10
        配置.timeoutIntervalForResource = 12
        配置.waitsForConnectivity = false
        配置.urlCache = URLCache(
            memoryCapacity: 2 * 1024 * 1024,
            diskCapacity: 8 * 1024 * 1024
        )
        return URLSession(configuration: 配置)
    }()

    static func 发起GET请求(url: URL) async throws -> Data {
        var 请求 = URLRequest(url: url)
        请求.timeoutInterval = 10

        let (数据, 响应) = try await 网络会话.data(for: 请求)
        guard let http响应 = 响应 as? HTTPURLResponse else {
            throw 天气服务错误.数据解析失败
        }
        guard (200...299).contains(http响应.statusCode) else {
            throw 天气服务错误.网络请求失败(http响应.statusCode)
        }
        return 数据
    }

    static func 解析ISO本地时间(_ 字符串: String) -> Date? {
        共享日期格式器.实例.解析ISO本地时间(字符串)
    }

    static func 解析日期时分(_ 字符串: String) -> Date? {
        共享日期格式器.实例.解析日期时分(字符串)
    }

    static func 格式化时分(_ 日期: Date) -> String {
        共享日期格式器.实例.格式化时分(日期)
    }

    /// 根据 yyyy-MM-dd 日期字符串转换为“今天 / 明天 / 周X”
    static func 格式化星期(_ 日期字符串: String, 基准日期: Date = Date()) -> String {
        guard let 目标日期 = 共享日期格式器.实例.解析年月日(日期字符串) else {
            return 日期字符串
        }

        let 日历 = Calendar.current
        if 日历.isDate(目标日期, inSameDayAs: 基准日期) {
            return "今天"
        }
        if let 明天 = 日历.date(byAdding: .day, value: 1, to: 基准日期),
           日历.isDate(目标日期, inSameDayAs: 明天) {
            return "明天"
        }

        return 共享日期格式器.实例.格式化星期(目标日期)
    }
}
