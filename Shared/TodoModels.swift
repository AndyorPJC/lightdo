import Foundation

/// 一条待办。
struct TodoItem: Codable, Identifiable, Equatable {
    var id: String
    var text: String
    var done: Bool
    /// 创建时间，用于排序（新条目在前）
    var createdAt: Double
    /// 完成时间，用于「已完成」区域排序
    var doneAt: Double?
}

/// 落盘的完整快照。
struct TodoSnapshot: Codable {
    var items: [TodoItem]
    var updatedAt: Double
}
