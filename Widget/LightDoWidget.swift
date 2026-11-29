import WidgetKit
import SwiftUI

struct LightDoEntry: TimelineEntry {
    let date: Date
    let count: Int
}

struct LightDoProvider: TimelineProvider {

    func placeholder(in context: Context) -> LightDoEntry {
        LightDoEntry(date: Date(), count: 0)
    }

    func getSnapshot(in context: Context, completion: @escaping (LightDoEntry) -> Void) {
        completion(LightDoEntry(date: Date(), count: SharedStore.count))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LightDoEntry>) -> Void) {
        let entry = LightDoEntry(date: Date(), count: SharedStore.count)
        // 兜底刷新：iOS 15 小组件刷新有预算限制（约 40~70 次/天）。
        // 真正的实时性靠 App 内的 WidgetCenter.reloadAllTimelines() 主动推。
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct LightDoWidgetEntryView: View {
    var entry: LightDoEntry

    var body: some View {
        VStack(spacing: 2) {
            Text("\(entry.count)")
                .font(.system(size: 46, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(.blue)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            Text("当前计数")
                .font(.caption2)
                .foregroundColor(.secondary)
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
