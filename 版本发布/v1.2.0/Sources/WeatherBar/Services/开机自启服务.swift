import Foundation
import ServiceManagement

/// 基于 macOS 原生 SMAppService 管理登录项开机自启
@MainActor
enum 开机自启服务 {
    static var 是否已开启: Bool {
        SMAppService.mainApp.status == .enabled
    }

    static func 设置开机自启(_ 开启: Bool) throws {
        if 开启 {
            if SMAppService.mainApp.status != .enabled {
                try SMAppService.mainApp.register()
            }
        } else {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            }
        }
    }
}
