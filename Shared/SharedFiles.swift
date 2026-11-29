import Foundation

/// App 与小组件共享的存储。
///
/// 用文件而不是 UserDefaults：容器不可用时 UserDefaults 会静默回退到私有域，
/// 把「读不到」伪装成「数据是 0」；文件读写会显式返回 nil。
enum SharedFiles {

    /// 必须与 Packaging/App.entitlements、Packaging/Widget.entitlements 三处一致。
    static let appGroup = "group.com.andypjc.lightdo"

    private static let fileName = "lightdo-todos.json"

    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)
    }

    static var fileURL: URL? {
        containerURL?.appendingPathComponent(fileName, isDirectory: false)
    }

    static func load() -> TodoSnapshot? {
        guard let url = fileURL,
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(TodoSnapshot.self, from: data)
    }

    @discardableResult
    static func save(items: [TodoItem]) -> Bool {
        guard let url = fileURL else { return false }
        let snapshot = TodoSnapshot(items: items, updatedAt: Date().timeIntervalSince1970)
        do {
            let data = try JSONEncoder().encode(snapshot)
            try data.write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }
}
