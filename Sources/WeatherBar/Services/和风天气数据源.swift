import Foundation

/// 和风天气（QWeather API v7）可选数据源
struct 和风天气数据源: 天气数据源协议 {
    let apiKey: String
    let apiHost: String

    private var 规范化Host: String {
        let 清理 = apiHost
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return 清理.isEmpty ? "devapi.qweather.com" : 清理
    }

    func 获取天气(纬度: Double, 经度: Double, 城市名: String) async throws -> 天气信息 {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else {
            throw 天气服务错误.缺少ApiKey
        }

        let 坐标参数 = String(format: "%.4f,%.4f", 经度, 纬度)
        let 实时URL = try 构建URL(路径: "/v7/weather/now", 查询项: [
            URLQueryItem(name: "location", value: 坐标参数),
            URLQueryItem(name: "key", value: key)
        ])
        let 逐小时URL = try 构建URL(路径: "/v7/weather/24h", 查询项: [
            URLQueryItem(name: "location", value: 坐标参数),
            URLQueryItem(name: "key", value: key)
        ])
        let 每日URL = try 构建URL(路径: "/v7/weather/7d", 查询项: [
            URLQueryItem(name: "location", value: 坐标参数),
            URLQueryItem(name: "key", value: key)
        ])

        async let 实时数据 = 天气工具.发起GET请求(url: 实时URL)
        async let 逐小时数据 = 天气工具.发起GET请求(url: 逐小时URL)
        async let 每日数据 = 天气工具.发起GET请求(url: 每日URL)

        let (nowData, hourlyData, dailyData) = try await (实时数据, 逐小时数据, 每日数据)
        return try Self.解析天气响应(
            实时数据: nowData,
            逐小时数据: hourlyData,
            每日数据: dailyData,
            城市名: 城市名
        )
    }

    func 搜索城市(关键词: String) async throws -> [城市信息] {
        let 清理词 = 关键词.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !清理词.isEmpty else { return [] }

        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else {
            throw 天气服务错误.缺少ApiKey
        }

        // 和风独立地理服务：若用户未填专属 Host，Geo 接口默认使用 geoapi.qweather.com
        let 地理Host = 规范化Host == "devapi.qweather.com" ? "geoapi.qweather.com" : 规范化Host
        var 组件 = URLComponents()
        组件.scheme = "https"
        组件.host = 地理Host
        组件.path = "/geo/v2/city/lookup"
        组件.queryItems = [
            URLQueryItem(name: "location", value: 清理词),
            URLQueryItem(name: "number", value: "8"),
            URLQueryItem(name: "key", value: key)
        ]
        guard let url = 组件.url else {
            throw 天气服务错误.地址无效
        }

        let 数据 = try await 天气工具.发起GET请求(url: url)
        return try Self.解析城市搜索响应(数据: 数据)
    }

    private func 构建URL(路径: String, 查询项: [URLQueryItem]) throws -> URL {
        var 组件 = URLComponents()
        组件.scheme = "https"
        组件.host = 规范化Host
        组件.path = 路径
        组件.queryItems = 查询项
        guard let url = 组件.url else {
            throw 天气服务错误.地址无效
        }
        return url
    }

    // MARK: - 响应解析（暴露给单元测试直接调用）

    static func 解析天气响应(
        实时数据: Data,
        逐小时数据: Data,
        每日数据: Data,
        城市名: String,
        当前时间: Date = Date()
    ) throws -> 天气信息 {
        let 解码器 = JSONDecoder()
        let 实时 = try 解码器.decode(和风实时响应.self, from: 实时数据)
        guard 实时.code == "200", let now = 实时.now else {
            throw 天气服务错误.接口返回异常("和风实况返回码 \(实时.code)")
        }

        let 逐小时 = try 解码器.decode(和风逐小时响应.self, from: 逐小时数据)
        guard 逐小时.code == "200" else {
            throw 天气服务错误.接口返回异常("和风逐小时返回码 \(逐小时.code)")
        }

        let 每日 = try 解码器.decode(和风每日响应.self, from: 每日数据)
        guard 每日.code == "200" else {
            throw 天气服务错误.接口返回异常("和风多日返回码 \(每日.code)")
        }

        let 逐小时列表: [逐小时预报项] = (逐小时.hourly ?? []).enumerated().map { 索引, 项 in
            逐小时预报项(
                id: 项.fxTime,
                时间文本: 索引 == 0 ? "现在" : 提取小时分钟(项.fxTime),
                温度: Double(项.temp) ?? 0,
                图标名称: 映射和风图标(代码: 项.icon),
                天气描述: 项.text
            )
        }

        let 每日列表: [每日预报项] = (每日.daily ?? []).map { 项 in
            每日预报项(
                id: 项.fxDate,
                日期文本: 天气工具.格式化星期(项.fxDate, 基准日期: 当前时间),
                最低温: Double(项.tempMin) ?? 0,
                最高温: Double(项.tempMax) ?? 0,
                图标名称: 映射和风图标(代码: 项.iconDay),
                天气描述: 项.textDay
            )
        }

        let 今日 = 每日.daily?.first
        let 日出 = 合并日期时间(日期串: 今日?.fxDate, 时分串: 今日?.sunrise)
        let 日落 = 合并日期时间(日期串: 今日?.fxDate, 时分串: 今日?.sunset)

        return 天气信息(
            城市名称: 城市名,
            更新时间: 当前时间,
            当前温度: Double(now.temp) ?? 0,
            体感温度: Double(now.feelsLike) ?? 0,
            相对湿度: Int(now.humidity) ?? 0,
            风速: Double(now.windSpeed) ?? 0,
            天气描述: now.text,
            图标名称: 映射和风图标(代码: now.icon),
            逐小时预报: 逐小时列表,
            每日预报: 每日列表,
            数据源: .qweather,
            日出时间: 日出,
            日落时间: 日落
        )
    }

    static func 解析城市搜索响应(数据: Data) throws -> [城市信息] {
        let 响应 = try JSONDecoder().decode(和风城市响应.self, from: 数据)
        guard 响应.code == "200" else {
            throw 天气服务错误.接口返回异常("和风城市搜索返回码 \(响应.code)")
        }
        return (响应.location ?? []).map { 项 in
            let 副标题 = [项.country, 项.adm1, 项.adm2]
                .filter { !$0.isEmpty && $0 != 项.name }
                .joined(separator: " · ")
            return 城市信息(
                名称: 项.name,
                副标题: 副标题,
                纬度: Double(项.lat) ?? 0,
                经度: Double(项.lon) ?? 0
            )
        }
    }

    static func 映射和风图标(代码: String) -> String {
        switch 代码 {
        case "100", "150":
            return 代码 == "150" ? "moon.stars.fill" : "sun.max.fill"
        case "101", "102", "103", "151", "152", "153":
            return 代码.hasPrefix("15") ? "cloud.moon.fill" : "cloud.sun.fill"
        case "104", "154":
            return "cloud.fill"
        case "300", "301", "305", "309", "350":
            return "cloud.drizzle.fill"
        case "302", "303", "304":
            return "cloud.bolt.rain.fill"
        case "306", "307", "308", "310", "311", "312", "314", "315", "316", "317", "318", "351", "399":
            return "cloud.heavyrain.fill"
        case "313", "404", "405", "406", "456":
            return "cloud.sleet.fill"
        case "400", "401", "402", "403", "407", "408", "409", "410", "457", "499":
            return "cloud.snow.fill"
        case "500", "501", "502", "509", "510", "511", "512", "513", "514", "515":
            return "cloud.fog.fill"
        case "503", "504", "507", "508":
            return "sun.dust.fill"
        default:
            return "cloud.fill"
        }
    }

    private static func 合并日期时间(日期串: String?, 时分串: String?) -> Date? {
        guard let 日期串, let 时分串, !时分串.isEmpty else { return nil }
        let 格式 = DateFormatter()
        格式.locale = Locale(identifier: "en_US_POSIX")
        格式.dateFormat = "yyyy-MM-dd HH:mm"
        return 格式.date(from: "\(日期串) \(时分串)")
    }

    private static func 提取小时分钟(_ iso字符串: String) -> String {
        // 示例："2026-12-17T16:00+08:00"
        guard let t位置 = iso字符串.firstIndex(of: "T") else { return iso字符串 }
        let 起始 = iso字符串.index(after: t位置)
        let 截取 = iso字符串[起始...]
        return String(截取.prefix(5))
    }
}

// MARK: - 和风天气原始响应结构

private struct 和风实时响应: Decodable {
    struct Now: Decodable {
        let temp: String
        let feelsLike: String
        let icon: String
        let text: String
        let windSpeed: String
        let humidity: String
    }

    let code: String
    let now: Now?
}

private struct 和风逐小时响应: Decodable {
    struct HourlyItem: Decodable {
        let fxTime: String
        let temp: String
        let icon: String
        let text: String
    }

    let code: String
    let hourly: [HourlyItem]?
}

private struct 和风每日响应: Decodable {
    struct DailyItem: Decodable {
        let fxDate: String
        let tempMax: String
        let tempMin: String
        let iconDay: String
        let textDay: String
        let sunrise: String?
        let sunset: String?
    }

    let code: String
    let daily: [DailyItem]?
}

private struct 和风城市响应: Decodable {
    struct LocationItem: Decodable {
        let name: String
        let lat: String
        let lon: String
        let adm2: String
        let adm1: String
        let country: String
    }

    let code: String
    let location: [LocationItem]?
}
