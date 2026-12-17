import Foundation

/// Open-Meteo 免费免 Key 天气数据源
struct OpenMeteo数据源: 天气数据源协议 {
    func 获取天气(纬度: Double, 经度: Double, 城市名: String) async throws -> 天气信息 {
        var 组件 = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        组件?.queryItems = [
            URLQueryItem(name: "latitude", value: String(纬度)),
            URLQueryItem(name: "longitude", value: String(经度)),
            URLQueryItem(name: "current", value: "temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day"),
            URLQueryItem(name: "hourly", value: "temperature_2m,weather_code,is_day"),
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "7")
        ]
        guard let url = 组件?.url else {
            throw 天气服务错误.地址无效
        }

        let 数据 = try await 天气工具.发起GET请求(url: url)
        return try Self.解析天气响应(数据: 数据, 城市名: 城市名)
    }

    func 搜索城市(关键词: String) async throws -> [城市信息] {
        let 清理词 = 关键词.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !清理词.isEmpty else { return [] }

        var 组件 = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")
        组件?.queryItems = [
            URLQueryItem(name: "name", value: 清理词),
            URLQueryItem(name: "count", value: "8"),
            URLQueryItem(name: "language", value: "zh"),
            URLQueryItem(name: "format", value: "json")
        ]
        guard let url = 组件?.url else {
            throw 天气服务错误.地址无效
        }

        let 数据 = try await 天气工具.发起GET请求(url: url)
        return try Self.解析城市搜索响应(数据: 数据)
    }

    // MARK: - 解码与映射（暴露给单元测试直接调用）

    static func 解析天气响应(数据: Data, 城市名: String, 当前时间: Date = Date()) throws -> 天气信息 {
        let 解码器 = JSONDecoder()
        let 响应 = try 解码器.decode(OpenMeteo预报响应.self, from: 数据)

        let 当前状态 = 映射WMO天气(代码: 响应.current.weatherCode, 是否白天: 响应.current.isDay == 1)
        let 逐小时 = 提取未来逐小时(hourly: 响应.hourly, 当前时间: 当前时间)
        let 每日 = 提取每日预报(daily: 响应.daily, 基准日期: 当前时间)
        let 日出 = 解析太阳时间(响应.daily.sunrise?.first)
        let 日落 = 解析太阳时间(响应.daily.sunset?.first)

        return 天气信息(
            城市名称: 城市名,
            更新时间: 当前时间,
            当前温度: 响应.current.temperature2m,
            体感温度: 响应.current.apparentTemperature,
            相对湿度: Int(响应.current.relativeHumidity2m.rounded()),
            风速: 响应.current.windSpeed10m,
            天气描述: 当前状态.描述,
            图标名称: 当前状态.图标,
            逐小时预报: 逐小时,
            每日预报: 每日,
            数据源: .openMeteo,
            日出时间: 日出,
            日落时间: 日落
        )
    }

    static func 解析城市搜索响应(数据: Data) throws -> [城市信息] {
        let 响应 = try JSONDecoder().decode(OpenMeteo地理响应.self, from: 数据)
        return (响应.results ?? []).map { 项 in
            let 区域部分 = [项.country, 项.admin1]
                .compactMap { $0 }
                .filter { !$0.isEmpty }
                .joined(separator: " · ")
            return 城市信息(
                名称: 项.name,
                副标题: 区域部分,
                纬度: 项.latitude,
                经度: 项.longitude
            )
        }
    }

    static func 映射WMO天气(代码: Int, 是否白天: Bool) -> (描述: String, 图标: String) {
        switch 代码 {
        case 0:
            return ("晴", 是否白天 ? "sun.max.fill" : "moon.stars.fill")
        case 1:
            return ("大部晴朗", 是否白天 ? "sun.max.fill" : "moon.stars.fill")
        case 2:
            return ("多云", 是否白天 ? "cloud.sun.fill" : "cloud.moon.fill")
        case 3:
            return ("阴", "cloud.fill")
        case 45, 48:
            return ("雾", "cloud.fog.fill")
        case 51, 53, 55:
            return ("毛毛雨", "cloud.drizzle.fill")
        case 56, 57:
            return ("冻毛毛雨", "cloud.sleet.fill")
        case 61, 63, 65:
            let 描述 = 代码 == 61 ? "小雨" : (代码 == 63 ? "中雨" : "大雨")
            return (描述, 代码 == 65 ? "cloud.heavyrain.fill" : "cloud.rain.fill")
        case 66, 67:
            return ("冻雨", "cloud.sleet.fill")
        case 71, 73, 75, 77:
            return ("降雪", "cloud.snow.fill")
        case 80, 81, 82:
            return ("阵雨", "cloud.heavyrain.fill")
        case 85, 86:
            return ("阵雪", "cloud.snow.fill")
        case 95:
            return ("雷阵雨", "cloud.bolt.rain.fill")
        case 96, 99:
            return ("雷阵雨伴冰雹", "cloud.bolt.rain.fill")
        default:
            return ("未知天气", "cloud.fill")
        }
    }

    private static func 提取未来逐小时(hourly: OpenMeteo预报响应.Hourly, 当前时间: Date) -> [逐小时预报项] {
        let 格式器 = DateFormatter()
        格式器.locale = Locale(identifier: "en_US_POSIX")
        格式器.dateFormat = "yyyy-MM-dd'T'HH:mm"

        let 显示格式 = DateFormatter()
        显示格式.locale = Locale(identifier: "zh_CN")
        显示格式.dateFormat = "HH:mm"

        // 只取不早于当前整点前 30 分钟的未来 24 个小时点
        let 起始阈值 = 当前时间.addingTimeInterval(-1800)
        var 结果: [逐小时预报项] = []
        let 总数 = min(hourly.time.count, hourly.temperature2m.count, hourly.weatherCode.count)

        for 索引 in 0..<总数 {
            let 时间串 = hourly.time[索引]
            guard let 日期 = 格式器.date(from: 时间串), 日期 >= 起始阈值 else { continue }
            let 白天 = 索引 < hourly.isDay.count ? (hourly.isDay[索引] == 1) : true
            let 状态 = 映射WMO天气(代码: hourly.weatherCode[索引], 是否白天: 白天)
            结果.append(逐小时预报项(
                id: 时间串,
                时间文本: 结果.isEmpty ? "现在" : 显示格式.string(from: 日期),
                温度: hourly.temperature2m[索引],
                图标名称: 状态.图标,
                天气描述: 状态.描述
            ))
            if 结果.count >= 24 { break }
        }
        return 结果
    }

    private static func 解析太阳时间(_ 字符串: String?) -> Date? {
        guard let 字符串, !字符串.isEmpty else { return nil }
        let 格式 = DateFormatter()
        格式.locale = Locale(identifier: "en_US_POSIX")
        格式.dateFormat = "yyyy-MM-dd'T'HH:mm"
        return 格式.date(from: 字符串)
    }

    private static func 提取每日预报(daily: OpenMeteo预报响应.Daily, 基准日期: Date) -> [每日预报项] {
        let 总数 = min(
            daily.time.count,
            daily.weatherCode.count,
            daily.temperature2mMax.count,
            daily.temperature2mMin.count
        )
        return (0..<总数).map { 索引 in
            let 日期串 = daily.time[索引]
            let 状态 = 映射WMO天气(代码: daily.weatherCode[索引], 是否白天: true)
            return 每日预报项(
                id: 日期串,
                日期文本: 天气工具.格式化星期(日期串, 基准日期: 基准日期),
                最低温: daily.temperature2mMin[索引],
                最高温: daily.temperature2mMax[索引],
                图标名称: 状态.图标,
                天气描述: 状态.描述
            )
        }
    }
}

// MARK: - Open-Meteo 原始响应结构

private struct OpenMeteo预报响应: Decodable {
    struct Current: Decodable {
        let temperature2m: Double
        let apparentTemperature: Double
        let relativeHumidity2m: Double
        let windSpeed10m: Double
        let weatherCode: Int
        let isDay: Int

        enum CodingKeys: String, CodingKey {
            case temperature2m = "temperature_2m"
            case apparentTemperature = "apparent_temperature"
            case relativeHumidity2m = "relative_humidity_2m"
            case windSpeed10m = "wind_speed_10m"
            case weatherCode = "weather_code"
            case isDay = "is_day"
        }
    }

    struct Hourly: Decodable {
        let time: [String]
        let temperature2m: [Double]
        let weatherCode: [Int]
        let isDay: [Int]

        enum CodingKeys: String, CodingKey {
            case time
            case temperature2m = "temperature_2m"
            case weatherCode = "weather_code"
            case isDay = "is_day"
        }
    }

    struct Daily: Decodable {
        let time: [String]
        let weatherCode: [Int]
        let temperature2mMax: [Double]
        let temperature2mMin: [Double]
        let sunrise: [String]?
        let sunset: [String]?

        enum CodingKeys: String, CodingKey {
            case time
            case weatherCode = "weather_code"
            case temperature2mMax = "temperature_2m_max"
            case temperature2mMin = "temperature_2m_min"
            case sunrise
            case sunset
        }
    }

    let current: Current
    let hourly: Hourly
    let daily: Daily
}

private struct OpenMeteo地理响应: Decodable {
    struct ResultItem: Decodable {
        let name: String
        let latitude: Double
        let longitude: Double
        let country: String?
        let admin1: String?
    }

    let results: [ResultItem]?
}
