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

/// 共享网络与日期格式化工具
enum 天气工具 {
    static func 发起GET请求(url: URL) async throws -> Data {
        var 请求 = URLRequest(url: url)
        请求.timeoutInterval = 15

        let (数据, 响应) = try await URLSession.shared.data(for: 请求)
        guard let http响应 = 响应 as? HTTPURLResponse else {
            throw 天气服务错误.数据解析失败
        }
        guard (200...299).contains(http响应.statusCode) else {
            throw 天气服务错误.网络请求失败(http响应.statusCode)
        }
        return 数据
    }

    /// 根据 yyyy-MM-dd 日期字符串转换为“今天 / 明天 / 周X”
    static func 格式化星期(_ 日期字符串: String, 基准日期: Date = Date()) -> String {
        let 日期解析 = DateFormatter()
        日期解析.locale = Locale(identifier: "en_US_POSIX")
        日期解析.dateFormat = "yyyy-MM-dd"
        guard let 目标日期 = 日期解析.date(from: 日期字符串) else {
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

        let 星期格式 = DateFormatter()
        星期格式.locale = Locale(identifier: "zh_CN")
        星期格式.dateFormat = "EEE"
        return 星期格式.string(from: 目标日期)
    }
}
