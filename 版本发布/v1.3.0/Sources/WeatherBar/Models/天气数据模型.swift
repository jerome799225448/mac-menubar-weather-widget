import Foundation

/// 天气数据源类型
enum 数据源类型: String, Codable, CaseIterable, Identifiable, Sendable {
    case openMeteo = "openMeteo"
    case qweather = "qweather"

    var id: String { rawValue }

    var 显示名称: String {
        switch self {
        case .openMeteo:
            return "Open-Meteo（免 Key）"
        case .qweather:
            return "和风天气（需 API Key）"
        }
    }
}

/// 定位模式
enum 定位模式: String, Codable, Sendable {
    case 自动定位
    case 手动城市
}

/// 已保存或搜索到的城市信息
struct 城市信息: Codable, Equatable, Identifiable, Sendable {
    var id: String { "\(名称)_\(String(format: "%.4f", 纬度))_\(String(format: "%.4f", 经度))" }
    let 名称: String
    let 副标题: String
    let 纬度: Double
    let 经度: Double
}

/// 逐小时预报单项
struct 逐小时预报项: Equatable, Identifiable, Sendable {
    let id: String
    let 时间文本: String
    let 温度: Double
    let 图标名称: String
    let 天气描述: String
}

/// 每日预报单项
struct 每日预报项: Equatable, Identifiable, Sendable {
    let id: String
    let 日期文本: String
    let 最低温: Double
    let 最高温: Double
    let 图标名称: String
    let 天气描述: String
}

/// 标准化天气数据包（固定摄氏度 ℃）
struct 天气信息: Equatable, Sendable {
    let 城市名称: String
    let 更新时间: Date
    let 当前温度: Double
    let 体感温度: Double
    let 相对湿度: Int
    let 风速: Double
    let 天气描述: String
    let 图标名称: String
    let 逐小时预报: [逐小时预报项]
    let 每日预报: [每日预报项]
    let 数据源: 数据源类型
    let 日出时间: Date?
    let 日落时间: Date?

    init(
        城市名称: String,
        更新时间: Date,
        当前温度: Double,
        体感温度: Double,
        相对湿度: Int,
        风速: Double,
        天气描述: String,
        图标名称: String,
        逐小时预报: [逐小时预报项],
        每日预报: [每日预报项],
        数据源: 数据源类型,
        日出时间: Date? = nil,
        日落时间: Date? = nil
    ) {
        self.城市名称 = 城市名称
        self.更新时间 = 更新时间
        self.当前温度 = 当前温度
        self.体感温度 = 体感温度
        self.相对湿度 = 相对湿度
        self.风速 = 风速
        self.天气描述 = 天气描述
        self.图标名称 = 图标名称
        self.逐小时预报 = 逐小时预报
        self.每日预报 = 每日预报
        self.数据源 = 数据源
        self.日出时间 = 日出时间
        self.日落时间 = 日落时间
    }
}

/// 用户持久化配置
struct 应用配置: Codable, Equatable, Sendable {
    var 当前数据源: 数据源类型 = .openMeteo
    var 当前定位模式: 定位模式 = .自动定位
    var 手动城市: 城市信息? = nil
    var 上次自动城市: 城市信息? = nil
    var 和风Key: String = ""
    var 和风Host: String = "devapi.qweather.com"
}
