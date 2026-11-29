import Foundation

/// App 与小组件共享的存储层。
///
/// 关键点：iOS 的 Widget 扩展是独立进程，看不到主 App 的沙盒。
/// 两边必须通过 App Group 容器共享数据，否则小组件永远读到默认值。
enum SharedStore {

    /// 必须与 Packaging/App.entitlements 和 Packaging/Widget.entitlements 里的值完全一致。
    static let appGroup = "group.com.andypjc.lightdo"

    private static let countKey = "counter.value"

    /// App Group 容器地址。返回 nil 说明 entitlement 没生效，
    /// 这时小组件一定拿不到数据——所以用它做自检。
    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)
    }

    static var isAppGroupAvailable: Bool {
        containerURL != nil
    }

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroup) ?? .standard
    }

    static var count: Int {
        get { defaults.integer(forKey: countKey) }
        set {
            defaults.set(newValue, forKey: countKey)
            // 让小组件进程尽快看到新值（方法已废弃但在这里仍然有效且必要）
            defaults.synchronize()
        }
    }
}
