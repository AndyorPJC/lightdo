import WidgetKit
import SwiftUI

/// 只读快照：小组件里只展示未完成的待办。
struct LightDoEntry: TimelineEntry {
    let date: Date
    let items: [TodoItem]
}

struct LightDoProvider: TimelineProvider {

    func placeholder(in context: Context) -> LightDoEntry {
        LightDoEntry(date: Date(), items: [
            TodoItem(id: "p1", text: "买牛奶", done: false, createdAt: 0, doneAt: nil),
            TodoItem(id: "p2", text: "回复邮件", done: false, createdAt: 0, doneAt: nil),
            TodoItem(id: "p3", text: "整理桌面", done: false, createdAt: 0, doneAt: nil)
        ])
    }

    func getSnapshot(in context: Context, completion: @escaping (LightDoEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LightDoEntry>) -> Void) {
        let entry = makeEntry()

        // iOS 15 小组件刷新有预算限制（约 40~70 次/天）。
        // 真正的实时性靠主 App 改动后的 WidgetCenter.reloadAllTimelines() 主动推。
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date())
            ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func makeEntry() -> LightDoEntry {
        let all = SharedFiles.load()?.items ?? []
        let active = all.filter { !$0.done }.sorted { $0.createdAt > $1.createdAt }
        return LightDoEntry(date: Date(), items: active)
    }
}

struct LightDoWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    var entry: LightDoEntry

    var body: some View {
        if family == .systemSmall {
            small
        } else {
            medium
        }
    }

    // MARK: - 小尺寸：剩余数量 + 最近一条

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(entry.items.count)")
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .foregroundColor(Theme.accent)
                .minimumScaleFactor(0.6)
                .lineLimit(1)

            Text("项待办")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.secondary)
                .padding(.top, 2)

            Spacer(minLength: 0)

            if let first = entry.items.first {
                Text(first.text)
                    .font(.system(size: 13))
                    .lineLimit(2)
            } else {
                Text("全部完成")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: - 中尺寸：待办列表

    private var medium: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("轻待办")
                    .font(.system(size: 14, weight: .semibold))

                Spacer(minLength: 8)

                Text("\(entry.items.count)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
            }

            if entry.items.isEmpty {
                Text("全部完成")
                    .font(.system(size: 13.5))
                    .foregroundColor(.secondary)

                Spacer(minLength: 0)
            } else {
                VStack(alignment: .leading, spacing: 9) {
                    ForEach(Array(entry.items.prefix(4))) { item in
                        HStack(spacing: 9) {
                            Circle()
                                .strokeBorder(Theme.ring, lineWidth: 1.4)
                                .frame(width: 13, height: 13)

                            Text(item.text)
                                .font(.system(size: 13.5))
                                .lineLimit(1)
                        }
                    }
                }

                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 15)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct LightDoWidget: Widget {
    let kind: String = "LightDoWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LightDoProvider()) { entry in
            LightDoWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("轻待办")
        .description("在桌面查看未完成的待办。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
