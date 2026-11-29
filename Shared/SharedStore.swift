import Foundation

/// App 与小组件共享的数据快照。
struct SharedSnapshot: Codable {
    var count: Int
    var updatedAt: TimeInterval
}

/// App 与小组件共享的存储层。
///
/// 为什么用文件而不是 UserDefaults：
/// 1. UserDefaults 在扩展进程里有 cfprefsd 缓存，跨进程更新不一定及时；
/// 2. 当 App Group 不可用时，UserDefaults(suiteName:) 会静默回退到本 App 私有域，
///    表现就是「读到 0」而不是报错，非常难查。
/// 直接读写文件时，容器不存在就是 nil，失败是显式的。
enum SharedStore {

    /// 必须与 Packaging/App.entitlements 和 Packaging/Widget.entitlements 里的值完全一致。
    static let appGroup = "group.com.andypjc.lightdo"

    private static let fileName = "lightdo-shared.json"
    private static let pingName = "lightdo-widget-ping.json"

    /// App Group 容器地址。返回 nil 说明 entitlement 没生效。
    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)
    }

    static var isAppGroupAvailable: Bool {
        containerURL != nil
    }

    static var fileURL: URL? {
        containerURL?.appendingPathComponent(fileName, isDirectory: false)
    }

    // MARK: - 数据

    /// 读取失败返回 nil —— 调用方必须区分「没有数据」和「数据本身就是 0」。
    static func load() -> SharedSnapshot? {
        guard let url = fileURL,
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(SharedSnapshot.self, from: data)
    }

    @discardableResult
    static func save(_ snapshot: SharedSnapshot) -> Bool {
        guard let url = fileURL else { return false }
        do {
            let data = try JSONEncoder().encode(snapshot)
            try data.write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    static var count: Int {
        load()?.count ?? 0
    }

    @discardableResult
    static func setCount(_ value: Int) -> Bool {
        save(SharedSnapshot(count: value, updatedAt: Date().timeIntervalSince1970))
    }

    // MARK: - 诊断：小组件心跳
    //
    // 小组件每次构建时间线都会往共享容器写一个时间戳。
    // 只要它能写成功，说明小组件拿到的就是主 App 用的那个容器。
    // 主 App 把收到的最近一次心跳显示出来，就能判断「小组件活着吗、看到的是哪个容器」。

    static var pingURL: URL? {
        containerURL?.appendingPathComponent(pingName, isDirectory: false)
    }

    @discardableResult
    static func writeWidgetPing() -> Bool {
        guard let url = pingURL else { return false }
        let payload: [String: Double] = ["at": Date().timeIntervalSince1970]
        guard let data = try? JSONEncoder().encode(payload) else { return false }
        do {
            try data.write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    static func lastWidgetPing() -> TimeInterval? {
        guard let url = pingURL, let data = try? Data(contentsOf: url) else { return nil }
        let payload = try? JSONDecoder().decode([String: Double].self, from: data)
        return payload?["at"]
    }
}
