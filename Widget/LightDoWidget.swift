import WidgetKit
import SwiftUI

/// count 为 nil 表示「读不到共享数据」，而不是「计数是 0」。
/// 这两种情况在界面上必须能区分开，否则排查时会误判。
struct LightDoEntry: TimelineEntry {
    let date: Date
    let count: Int?
}

struct LightDoProvider: TimelineProvider {

    func placeholder(in context: Context) -> LightDoEntry {
        LightDoEntry(date: Date(), count: 0)
    }

    func getSnapshot(in context: Context, completion: @escaping (LightDoEntry) -> Void) {
        completion(LightDoEntry(date: Date(), count: SharedStore.load()?.count))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LightDoEntry>) -> Void) {
        let entry = LightDoEntry(date: Date(), count: SharedStore.load()?.count)

        // 兜底刷新：iOS 15 小组件刷新有预算限制（约 40~70 次/天）。
        // 真正的实时性靠 App 内的 WidgetCenter.reloadAllTimelines() 主动推。
        // 这里在「读不到数据」时用更短的间隔重试，便于刚装好时尽快自愈。
        let minutes = entry.count == nil ? 5 : 30
        let next = Calendar.current.date(byAdding: .minute, value: minutes, to: Date())
            ?? Date().addingTimeInterval(TimeInterval(minutes * 60))
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct LightDoWidgetEntryView: View {
    var entry: LightDoEntry

    var body: some View {
        VStack(spacing: 2) {
            if let count = entry.count {
                Text("\(count)")
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.blue)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Text("当前计数")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            } else {
                Text("—")
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .foregroundColor(.orange)
                Text("等待同步")
                    .font(.caption2)
                    .foregroundColor(.orange)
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
