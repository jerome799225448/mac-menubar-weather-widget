import Foundation
import XCTest
@testable import WeatherBar

final class 数据解析测试: XCTestCase {
    func testOpenMeteo天气码昼夜映射() {
        let 白天晴 = OpenMeteo数据源.映射WMO天气(代码: 0, 是否白天: true)
        XCTAssertEqual(白天晴.描述, "晴")
        XCTAssertEqual(白天晴.图标, "sun.max.fill")

        let 夜间晴 = OpenMeteo数据源.映射WMO天气(代码: 0, 是否白天: false)
        XCTAssertEqual(夜间晴.描述, "晴")
        XCTAssertEqual(夜间晴.图标, "moon.stars.fill")

        let 雷阵雨 = OpenMeteo数据源.映射WMO天气(代码: 95, 是否白天: true)
        XCTAssertEqual(雷阵雨.描述, "雷阵雨")
        XCTAssertEqual(雷阵雨.图标, "cloud.bolt.rain.fill")
    }

    func testOpenMeteo天气JSON解析() throws {
        let 基准时间 = Date(timeIntervalSince1970: 1_797_494_400) // 任意固定基准时刻
        let 小时格式 = DateFormatter()
        小时格式.locale = Locale(identifier: "en_US_POSIX")
        小时格式.dateFormat = "yyyy-MM-dd'T'HH:mm"

        let 日期格式 = DateFormatter()
        日期格式.locale = Locale(identifier: "en_US_POSIX")
        日期格式.dateFormat = "yyyy-MM-dd"

        let 当前小时串 = 小时格式.string(from: 基准时间)
        let 下一小时串 = 小时格式.string(from: 基准时间.addingTimeInterval(3600))
        let 今天串 = 日期格式.string(from: 基准时间)
        let 明天串 = 日期格式.string(from: 基准时间.addingTimeInterval(86400))

        let json = """
        {
          "current": {
            "temperature_2m": 21.6,
            "apparent_temperature": 20.4,
            "relative_humidity_2m": 58.0,
            "wind_speed_10m": 11.2,
            "weather_code": 2,
            "is_day": 1
          },
          "hourly": {
            "time": ["\(当前小时串)", "\(下一小时串)"],
            "temperature_2m": [21.6, 20.5],
            "weather_code": [2, 3],
            "is_day": [1, 0]
          },
          "daily": {
            "time": ["\(今天串)", "\(明天串)"],
            "weather_code": [2, 61],
            "temperature_2m_max": [24.0, 19.0],
            "temperature_2m_min": [14.0, 12.0]
          }
        }
        """.data(using: .utf8)!

        let 结果 = try OpenMeteo数据源.解析天气响应(
            数据: json,
            城市名: "北京",
            当前时间: 基准时间
        )

        XCTAssertEqual(结果.城市名称, "北京")
        XCTAssertEqual(结果.当前温度, 21.6, accuracy: 0.01)
        XCTAssertEqual(结果.体感温度, 20.4, accuracy: 0.01)
        XCTAssertEqual(结果.相对湿度, 58)
        XCTAssertEqual(结果.风速, 11.2, accuracy: 0.01)
        XCTAssertEqual(结果.天气描述, "多云")
        XCTAssertEqual(结果.逐小时预报.count, 2)
        XCTAssertEqual(结果.逐小时预报.first?.时间文本, "现在")
        XCTAssertEqual(结果.每日预报.count, 2)
        XCTAssertEqual(结果.每日预报[0].日期文本, "今天")
        XCTAssertEqual(结果.每日预报[1].日期文本, "明天")
        XCTAssertEqual(结果.数据源, .openMeteo)
    }

    func test和风天气JSON解析() throws {
        let 实时JSON = """
        {
          "code": "200",
          "now": {
            "temp": "23",
            "feelsLike": "22",
            "icon": "100",
            "text": "晴",
            "windSpeed": "12",
            "humidity": "45"
          }
        }
        """.data(using: .utf8)!

        let 逐小时JSON = """
        {
          "code": "200",
          "hourly": [
            { "fxTime": "2026-12-17T16:00+08:00", "temp": "23", "icon": "100", "text": "晴" },
            { "fxTime": "2026-12-17T17:00+08:00", "temp": "21", "icon": "101", "text": "多云" }
          ]
        }
        """.data(using: .utf8)!

        let 每日JSON = """
        {
          "code": "200",
          "daily": [
            { "fxDate": "2026-12-17", "tempMax": "25", "tempMin": "15", "iconDay": "100", "textDay": "晴" }
          ]
        }
        """.data(using: .utf8)!

        let 结果 = try 和风天气数据源.解析天气响应(
            实时数据: 实时JSON,
            逐小时数据: 逐小时JSON,
            每日数据: 每日JSON,
            城市名: "上海"
        )

        XCTAssertEqual(结果.城市名称, "上海")
        XCTAssertEqual(结果.当前温度, 23.0, accuracy: 0.01)
        XCTAssertEqual(结果.体感温度, 22.0, accuracy: 0.01)
        XCTAssertEqual(结果.相对湿度, 45)
        XCTAssertEqual(结果.风速, 12.0, accuracy: 0.01)
        XCTAssertEqual(结果.图标名称, "sun.max.fill")
        XCTAssertEqual(结果.逐小时预报.count, 2)
        XCTAssertEqual(结果.逐小时预报[1].时间文本, "17:00")
        XCTAssertEqual(结果.每日预报.count, 1)
        XCTAssertEqual(结果.数据源, .qweather)
    }

    func testOpenMeteo城市搜索解析() throws {
        let json = """
        {
          "results": [
            {
              "name": "杭州市",
              "latitude": 30.2936,
              "longitude": 120.1614,
              "country": "中国",
              "admin1": "浙江省"
            }
          ]
        }
        """.data(using: .utf8)!

        let 列表 = try OpenMeteo数据源.解析城市搜索响应(数据: json)
        XCTAssertEqual(列表.count, 1)
        XCTAssertEqual(列表[0].名称, "杭州市")
        XCTAssertEqual(列表[0].副标题, "中国 · 浙江省")
    }
}
