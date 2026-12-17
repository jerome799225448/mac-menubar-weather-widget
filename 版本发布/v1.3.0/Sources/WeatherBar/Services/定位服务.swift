import CoreLocation
import Foundation

/// 定位结果
struct 定位坐标结果: Sendable {
    let 纬度: Double?
    let 经度: Double?
    let 城市名称: String
}

/// 定位异常定义
enum 定位错误: LocalizedError {
    case 权限被拒绝
    case 服务不可用
    case 定位超时
    case 获取失败(String)

    var errorDescription: String? {
        switch self {
        case .权限被拒绝:
            return "未获得定位权限，请在「系统设置 → 隐私与安全性 → 定位服务」中开启，或直接手动搜索城市。"
        case .服务不可用:
            return "系统定位服务未开启，请先开启定位服务或手动搜索城市。"
        case .定位超时:
            return "系统定位超时，建议检查 Wi-Fi 状态或手动搜索城市。"
        case .获取失败(let 详情):
            return "定位失败：\(详情)"
        }
    }
}

/// 封装 macOS CoreLocation 一次性自动定位与中文城市名解析
@MainActor
final class 定位服务: NSObject, CLLocationManagerDelegate {
    private let 定位管理器 = CLLocationManager()
    private var 定位续体: CheckedContinuation<CLLocation, Error>?
    private var 超时任务: Task<Void, Never>?
    /// 缓存系统定位失效状态，避免无 Wi-Fi 定位设备每次刷新重复等待超时
    private var 系统定位本次不可用: Bool = false

    override init() {
        super.init()
        定位管理器.delegate = self
        定位管理器.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    /// 获取当前位置坐标及中文城市名（系统定位不可用时自动降级 IP 定位）
    func 获取当前位置(强制重试系统定位: Bool = false) async throws -> 定位坐标结果 {
        if 强制重试系统定位 {
            系统定位本次不可用 = false
        }

        let 状态 = 定位管理器.authorizationStatus
        if !系统定位本次不可用, CLLocationManager.locationServicesEnabled(), 状态 != .denied, 状态 != .restricted {
            do {
                let 位置 = try await 请求单次定位(当前权限: 状态)
                let 城市名 = await 反解析中文城市名(位置: 位置)
                return 定位坐标结果(
                    纬度: 位置.coordinate.latitude,
                    经度: 位置.coordinate.longitude,
                    城市名称: 城市名
                )
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                系统定位本次不可用 = true
                // 系统 Wi-Fi 定位不可用时走网络 IP 定位兜底
                if let ip城市 = await 获取IP城市名() {
                    return 定位坐标结果(纬度: nil, 经度: nil, 城市名称: ip城市)
                }
                throw error
            }
        }

        // 已确认不可用或未开启系统定位时，直接秒走 IP 定位兜底
        if let ip城市 = await 获取IP城市名() {
            return 定位坐标结果(纬度: nil, 经度: nil, 城市名称: ip城市)
        }
        throw 状态 == .denied || 状态 == .restricted ? 定位错误.权限被拒绝 : 定位错误.服务不可用
    }

    /// 通过国内免 Key IP 接口解析当前城市名（GB18030 编码）
    private func 获取IP城市名() async -> String? {
        guard let url = URL(string: "https://whois.pconline.com.cn/ipJson.jsp?json=true") else {
            return nil
        }
        var 请求 = URLRequest(url: url)
        请求.timeoutInterval = 3.5

        guard let (原始数据, 响应) = try? await 天气工具.网络会话.data(for: 请求),
              let http响应 = 响应 as? HTTPURLResponse,
              (200...299).contains(http响应.statusCode) else {
            return nil
        }

        let gbk编码 = String.Encoding(
            rawValue: CFStringConvertEncodingToNSStringEncoding(
                CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)
            )
        )
        let 文本 = String(data: 原始数据, encoding: gbk编码) ?? String(data: 原始数据, encoding: .utf8)
        guard let utf8数据 = 文本?.trimmingCharacters(in: .whitespacesAndNewlines).data(using: .utf8),
              let 解码 = try? JSONDecoder().decode(太平洋IP响应.self, from: utf8数据) else {
            return nil
        }

        let 城市 = 解码.city.trimmingCharacters(in: .whitespacesAndNewlines)
        let 省份 = 解码.pro.trimmingCharacters(in: .whitespacesAndNewlines)
        return !城市.isEmpty ? 城市 : (!省份.isEmpty ? 省份 : nil)
    }

    private func 请求单次定位(当前权限: CLAuthorizationStatus) async throws -> CLLocation {
        取消待处理定位(抛出错误: 定位错误.获取失败("已发起新的定位请求"))

        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                self.定位续体 = continuation

                if 当前权限 == .notDetermined {
                    self.定位管理器.requestWhenInUseAuthorization()
                    self.启动超时计时(秒数: 15)
                } else {
                    self.定位管理器.requestLocation()
                    self.启动超时计时(秒数: 4)
                }
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                self?.定位管理器.stopUpdatingLocation()
                self?.取消待处理定位(抛出错误: CancellationError())
            }
        }
    }

    private func 启动超时计时(秒数: Int) {
        超时任务?.cancel()
        超时任务 = Task { [weak self] in
            try? await Task.sleep(for: .seconds(秒数))
            guard !Task.isCancelled else { return }
            self?.定位管理器.stopUpdatingLocation()
            self?.取消待处理定位(抛出错误: 定位错误.定位超时)
        }
    }

    private func 取消待处理定位(抛出错误 错误: Error) {
        超时任务?.cancel()
        超时任务 = nil
        if let 续体 = 定位续体 {
            定位续体 = nil
            续体.resume(throwing: 错误)
        }
    }

    private func 完成定位(位置: CLLocation) {
        超时任务?.cancel()
        超时任务 = nil
        if let 续体 = 定位续体 {
            定位续体 = nil
            续体.resume(returning: 位置)
        }
    }

    private func 反解析中文城市名(位置: CLLocation) async -> String {
        let 编码器 = CLGeocoder()
        do {
            let 地标列表 = try await 编码器.reverseGeocodeLocation(
                位置,
                preferredLocale: Locale(identifier: "zh_CN")
            )
            if let 地标 = 地标列表.first {
                let 城市 = 地标.locality ?? 地标.administrativeArea ?? ""
                let 区县 = 地标.subLocality ?? ""
                if !城市.isEmpty && !区县.isEmpty && 城市 != 区县 {
                    return "\(城市) · \(区县)"
                }
                if !城市.isEmpty {
                    return 城市
                }
                if let 名称 = 地标.name, !名称.isEmpty {
                    return 名称
                }
            }
        } catch {
            // 反地理编码失败时降级展示，不阻断天气拉取
        }
        return "当前位置"
    }

    // MARK: - CLLocationManagerDelegate

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let 最新位置 = locations.last else { return }
        Task { @MainActor [weak self] in
            self?.完成定位(位置: 最新位置)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        let 映射错误: Error
        if let clError = error as? CLError, clError.code == .denied {
            映射错误 = 定位错误.权限被拒绝
        } else {
            映射错误 = 定位错误.获取失败(error.localizedDescription)
        }
        Task { @MainActor [weak self] in
            self?.取消待处理定位(抛出错误: 映射错误)
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let 状态 = manager.authorizationStatus
        Task { @MainActor [weak self] in
            guard let self else { return }
            if 状态 == .denied || 状态 == .restricted {
                self.取消待处理定位(抛出错误: 定位错误.权限被拒绝)
            } else if 状态 == .authorizedAlways, self.定位续体 != nil {
                self.启动超时计时(秒数: 5)
                self.定位管理器.requestLocation()
            }
        }
    }
}

private struct 太平洋IP响应: Decodable {
    let city: String
    let pro: String
}
