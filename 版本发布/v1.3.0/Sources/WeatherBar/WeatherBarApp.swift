import AppKit
import SwiftUI

@main
struct WeatherBarApp: App {
    @NSApplicationDelegateAdaptor(应用代理.self) private var 应用代理实例

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

/// 负责挂载支持彩色与动态 SwiftUI 视图的菜单栏状态项及弹窗
@MainActor
final class 应用代理: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let 模型 = 天气视图模型()
    private var 状态栏项: NSStatusItem?
    private var 弹窗: NSPopover?
    private var 标签宿主视图: 穿透点击宿主视图?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let 弹窗Controller = NSHostingController(rootView: 天气弹窗主视图(模型: 模型))
        弹窗Controller.sizingOptions = .preferredContentSize

        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.appearance = NSAppearance(named: .darkAqua)
        popover.delegate = self
        popover.contentViewController = 弹窗Controller
        self.弹窗 = popover

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.状态栏项 = item

        if let 按钮 = item.button {
            按钮.target = self
            按钮.action = #selector(切换弹窗显示)

            let 宿主 = 穿透点击宿主视图(rootView: 菜单栏标签视图(模型: 模型)) { [weak self] 新宽度 in
                self?.更新菜单栏宽度(新宽度)
            }
            宿主.translatesAutoresizingMaskIntoConstraints = true
            按钮.addSubview(宿主)
            self.标签宿主视图 = 宿主
            更新菜单栏宽度(宿主.fittingSize.width)
        }
    }

    private func 更新菜单栏宽度(_ 内容宽度: CGFloat) {
        guard let item = 状态栏项, let 宿主 = 标签宿主视图 else { return }
        let 目标宽度 = max(ceil(内容宽度) + 4, 42)
        if abs(item.length - 目标宽度) > 0.5 {
            item.length = 目标宽度
        }
        let 高度 = NSStatusBar.system.thickness
        宿主.frame = NSRect(x: 0, y: 0, width: 目标宽度, height: 高度)
    }

    @objc private func 切换弹窗显示(_ sender: AnyObject?) {
        guard let popover = 弹窗, let 按钮 = 状态栏项?.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            NSApp.activate(ignoringOtherApps: true)
            popover.show(relativeTo: 按钮.bounds, of: 按钮, preferredEdge: .minY)
            模型.弹窗已打开()
        }
    }

    func popoverWillShow(_ notification: Notification) {
        模型.弹窗显示中 = true
    }

    func popoverDidClose(_ notification: Notification) {
        模型.弹窗显示中 = false
    }
}

/// 允许点击事件直接穿透给 NSStatusBarButton，并自动回传内容宽度
private final class 穿透点击宿主视图: NSHostingView<菜单栏标签视图> {
    private let 宽度变化回调: (CGFloat) -> Void
    private var 上次上报宽度: CGFloat = 0

    init(rootView: 菜单栏标签视图, 宽度变化回调: @escaping (CGFloat) -> Void) {
        self.宽度变化回调 = 宽度变化回调
        super.init(rootView: rootView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @available(*, unavailable)
    required init(rootView: 菜单栏标签视图) {
        fatalError("init(rootView:) has not been implemented")
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }

    override func layout() {
        super.layout()
        let 宽度 = fittingSize.width
        guard abs(宽度 - 上次上报宽度) > 0.5 else { return }
        上次上报宽度 = 宽度
        Task { @MainActor [weak self] in
            self?.宽度变化回调(宽度)
        }
    }
}
