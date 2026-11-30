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
        Group {
            if family == .systemSmall {
                small
            } else {
                medium
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(DailyContent.widgetBackground())
    }

    // MARK: - 小尺寸

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(entry.items.count)")
                .font(.system(size: 46, weight: .bold, design: .rounded))
                .foregroundColor(Theme.ink)
                .minimumScaleFactor(0.6)
                .lineLimit(1)

            Text("项待办")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Theme.inkSecondary)
                .padding(.top, 1)

            Spacer(minLength: 8)

            if entry.items.isEmpty {
                Text("全部完成")
                    .font(.system(size: 13))
                    .foregroundColor(Theme.inkSecondary)
            } else {
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(Array(entry.items.prefix(2))) { item in
                        row(item, size: 13)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    // MARK: - 中尺寸

    private var medium: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("待办")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.inkSecondary)

                Spacer(minLength: 8)

                Text("\(entry.items.count)")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(Theme.ink)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
            }

            if entry.items.isEmpty {
                Text("全部完成")
                    .font(.system(size: 14))
                    .foregroundColor(Theme.inkSecondary)

                Spacer(minLength: 0)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(entry.items.prefix(3))) { item in
                        row(item, size: 14)
                    }
                }

                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
    }

    private func row(_ item: TodoItem, size: CGFloat) -> some View {
        HStack(spacing: 9) {
            Circle()
                .strokeBorder(Theme.inkSecondary.opacity(0.45), lineWidth: 1.4)
                .frame(width: 13, height: 13)

            Text(item.text)
                .font(.system(size: size))
                .foregroundColor(Theme.ink)
                .lineLimit(1)
        }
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
