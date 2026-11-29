import WidgetKit
import SwiftUI

/// 诊断版小组件（v3）。
///
/// count 为 nil 表示「读不到共享数据」，而不是「计数是 0」。
/// 界面上会额外显示：
///   - v3          版本标记：出现即说明新扩展在跑（不是旧缓存/占位符）
///   - 容OK/无容器  App Group 容器能否取到
///   - 文OK/无文件  共享文件能否读到
///   - pingOK/✗     能否写入共享容器（能写 = 和主 App 是同一个容器）
struct LightDoEntry: TimelineEntry {
    let date: Date
    let count: Int?
    let status: String
    let stamp: String
}

struct LightDoProvider: TimelineProvider {

    func placeholder(in context: Context) -> LightDoEntry {
        // 故意不用 0：如果屏幕上出现「占位」，就说明扩展根本没跑起来
        LightDoEntry(date: Date(), count: nil, status: "占位", stamp: "--:--")
    }

    func getSnapshot(in context: Context, completion: @escaping (LightDoEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LightDoEntry>) -> Void) {
        let entry = makeEntry()

        // 兜底刷新：iOS 15 小组件刷新有预算限制（约 40~70 次/天）。
        // 真正的实时性靠 App 内的 WidgetCenter.reloadAllTimelines() 主动推。
        let minutes = entry.count == nil ? 5 : 30
        let next = Calendar.current.date(byAdding: .minute, value: minutes, to: Date())
            ?? Date().addingTimeInterval(TimeInterval(minutes * 60))
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func makeEntry() -> LightDoEntry {
        let hasContainer = SharedStore.isAppGroupAvailable
        let snapshot = SharedStore.load()
        let pingOK = SharedStore.writeWidgetPing()

        var parts: [String] = []
        parts.append(hasContainer ? "容OK" : "无容器")
        parts.append(snapshot == nil ? "无文件" : "文OK")
        parts.append(pingOK ? "pingOK" : "ping✗")

        let stamp = snapshot.map { Self.timeString($0.updatedAt) } ?? "--:--"
        return LightDoEntry(
            date: Date(),
            count: snapshot?.count,
            status: parts.joined(separator: " "),
            stamp: stamp
        )
    }

    private static func timeString(_ ts: TimeInterval) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: Date(timeIntervalSince1970: ts))
    }
}

struct LightDoWidgetEntryView: View {
    var entry: LightDoEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack(spacing: 1) {
            Text(entry.count.map { String($0) } ?? "—")
                .font(.system(size: family == .systemSmall ? 40 : 46, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(entry.count == nil ? .orange : .blue)
                .minimumScaleFactor(0.5)
                .lineLimit(1)

            Text("v3 " + entry.status)
                .font(.system(size: 8, weight: .medium))
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            if family != .systemSmall {
                Text(entry.stamp)
                    .font(.system(size: 8))
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct LightDoWidget: Widget {
    let kind: String = "LightDoWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LightDoProvider()) { entry in
            LightDoWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("轻待办")
        .description("显示 App 里当前的计数。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
