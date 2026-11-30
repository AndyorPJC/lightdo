import SwiftUI
import WidgetKit

struct ContentView: View {

    @Environment(\.scenePhase) private var scenePhase

    @State private var items: [TodoItem] = []
    @State private var draft: String = ""
    @State private var showCompleted: Bool = true
    @State private var pendingUndo: (item: TodoItem, index: Int)?
    @State private var undoWork: DispatchWorkItem?

    @FocusState private var inputFocused: Bool

    private let hPadding: CGFloat = 20

    // MARK: - 派生数据

    private var activeItems: [TodoItem] {
        items.filter { !$0.done }.sorted { $0.createdAt > $1.createdAt }
    }

    private var doneItems: [TodoItem] {
        items.filter { $0.done }.sorted { ($0.doneAt ?? 0) > ($1.doneAt ?? 0) }
    }

    private var progress: Double {
        guard !items.isEmpty else { return 0 }
        return Double(doneItems.count) / Double(items.count)
    }

    private var canAdd: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            if items.isEmpty {
                emptyState
            } else {
                list
            }

            composer
        }
        .background(Theme.page.ignoresSafeArea())
        .overlay(alignment: .bottom) { undoBar }
        .onAppear(perform: reload)
        .onChange(of: scenePhase) { phase in
            if phase == .active { reload() }
        }
    }

    // MARK: - 顶部

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(dateString)
                .font(.system(size: 13, weight: .medium))
                .tracking(0.4)
                .foregroundColor(.secondary)

            Text("待办")
                .font(.system(size: 34, weight: .bold))
                .tracking(-0.6)
                .padding(.top, 10)

            if !items.isEmpty {
                progressCard
                    .padding(.top, 18)
            }

            tipView
                .padding(.top, 14)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, hPadding)
        .padding(.top, 14)
        .padding(.bottom, 16)
    }

    private var progressCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(Theme.line, lineWidth: 3.5)

                Circle()
                    .trim(from: 0, to: CGFloat(progress))
                    .stroke(Theme.accent, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))

                Text("\(Int((progress * 100).rounded()))%")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(progress > 0 ? Theme.accent : .secondary)
            }
            .frame(width: 46, height: 46)

            VStack(alignment: .leading, spacing: 3) {
                Text(activeItems.isEmpty ? "全部完成" : "今日进度")
                    .font(.system(size: 15, weight: .semibold))

                Text(activeItems.isEmpty
                     ? "共完成 \(items.count) 项"
                     : "已完成 \(doneItems.count) · 还剩 \(activeItems.count)")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: Color.black.opacity(0.07), radius: 14, x: 0, y: 6)
        .shadow(color: Color.black.opacity(0.04), radius: 2, x: 0, y: 1)
    }

    private var tipView: some View {
        HStack(alignment: .top, spacing: 7) {
            Image(systemName: "sparkles")
                .font(.system(size: 11, weight: .medium))
                .padding(.top, 2)

            Text(DailyContent.tip())
                .font(.system(size: 12.5))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundColor(.secondary)
        .padding(.horizontal, 2)
    }

    // MARK: - 列表

    private var list: some View {
        List {
            ForEach(activeItems) { item in
                activeRow(item)
            }

            if !doneItems.isEmpty {
                completedHeader

                if showCompleted {
                    ForEach(doneItems) { item in
                        completedRow(item)
                    }
                }
            }

            footerHint
        }
        .listStyle(.plain)
        .background(Theme.page)
        .environment(\.defaultMinListRowHeight, 0)
    }

    private func activeRow(_ item: TodoItem) -> some View {
        HStack(spacing: 14) {
            checkCircle(item)

            Text(item.text)
                .font(.system(size: 16.5))
                .lineLimit(3)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: Color.black.opacity(0.07), radius: 12, x: 0, y: 5)
        .shadow(color: Color.black.opacity(0.04), radius: 2, x: 0, y: 1)
        .contentShape(Rectangle())
        .onTapGesture { toggle(item) }
        .listRowInsets(EdgeInsets(top: 4, leading: hPadding, bottom: 4, trailing: hPadding))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                delete(item)
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }

    /// 已完成：去掉卡片，用发丝线分隔，视觉上主动下沉
    private func completedRow(_ item: TodoItem) -> some View {
        HStack(spacing: 14) {
            checkCircle(item)

            Text(item.text)
                .font(.system(size: 15.5))
                .foregroundColor(.secondary)
                .strikethrough(true, color: Theme.ring)
                .lineLimit(3)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 13)
        .contentShape(Rectangle())
        .onTapGesture { toggle(item) }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Theme.line)
                .frame(height: 0.5)
                .padding(.leading, 37)
        }
        .listRowInsets(EdgeInsets(top: 0, leading: hPadding, bottom: 0, trailing: hPadding))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                delete(item)
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }

    private func checkCircle(_ item: TodoItem) -> some View {
        ZStack {
            if item.done {
                Circle()
                    .fill(Theme.accent)
                    .frame(width: 23, height: 23)

                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
            } else {
                Circle()
                    .strokeBorder(Theme.ring, lineWidth: 1.6)
                    .frame(width: 23, height: 23)
            }
        }
        .frame(width: 23, height: 23)
    }

    private var completedHeader: some View {
        HStack(spacing: 6) {
            Text("已完成")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.secondary)

            Text("\(doneItems.count)")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.secondary.opacity(0.6))

            Spacer()

            Image(systemName: showCompleted ? "chevron.down" : "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 4)
        .padding(.top, 20)
        .padding(.bottom, 8)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.2)) {
                showCompleted.toggle()
            }
        }
        .listRowInsets(EdgeInsets(top: 0, leading: hPadding, bottom: 0, trailing: hPadding))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    private var footerHint: some View {
        Text("点圆圈标记完成 · 左滑删除")
            .font(.system(size: 11.5))
            .foregroundColor(.secondary.opacity(0.6))
            .frame(maxWidth: .infinity)
            .padding(.top, 22)
            .padding(.bottom, 8)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Theme.accent.opacity(0.08))
                    .frame(width: 76, height: 76)

                Image(systemName: "checkmark")
                    .font(.system(size: 30, weight: .light))
                    .foregroundColor(Theme.accent)
            }

            Text("还没有待办")
                .font(.system(size: 17, weight: .semibold))
                .padding(.top, 2)

            Text("在下方添加第一件要做的事")
                .font(.system(size: 13.5))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.bottom, 60)
    }

    // MARK: - 底部输入

    private var composer: some View {
        HStack(spacing: 10) {
            TextField("添加待办…", text: $draft)
                .font(.system(size: 16))
                .focused($inputFocused)
                .submitLabel(.done)
                .onSubmit(add)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                .shadow(color: Color.black.opacity(0.06), radius: 12, x: 0, y: 4)
                .shadow(color: Color.black.opacity(0.03), radius: 2, x: 0, y: 1)

            Button(action: add) {
                ZStack {
                    Circle()
                        .fill(canAdd ? Theme.accent : Theme.ring.opacity(0.3))
                        .frame(width: 46, height: 46)

                    Image(systemName: "arrow.up")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                }
            }
            .disabled(!canAdd)
            .accessibilityLabel("添加待办")
        }
        .padding(.horizontal, hPadding)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(Theme.page)
    }

    // MARK: - 撤销条

    @ViewBuilder
    private var undoBar: some View {
        if let pending = pendingUndo {
            HStack(spacing: 14) {
                Text("已删除「\(short(pending.item.text))」")
                    .font(.system(size: 13.5))
                    .foregroundColor(.white)
                    .lineLimit(1)

                Spacer(minLength: 8)

                Button("撤销") { undoDelete() }
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundColor(.white.opacity(0.85))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(Color(red: 0.169, green: 0.165, blue: 0.161))
            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
            .shadow(color: Color.black.opacity(0.18), radius: 18, x: 0, y: 8)
            .padding(.horizontal, hPadding)
            .padding(.bottom, 92)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    // MARK: - 行为

    private func add() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        let item = TodoItem(
            id: UUID().uuidString,
            text: String(text.prefix(200)),
            done: false,
            createdAt: Date().timeIntervalSince1970,
            doneAt: nil
        )

        withAnimation(.easeOut(duration: 0.22)) {
            items.insert(item, at: 0)
        }
        draft = ""
        persist()
    }

    private func toggle(_ item: TodoItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }

        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
            items[index].done.toggle()
            items[index].doneAt = items[index].done ? Date().timeIntervalSince1970 : nil
        }
        persist()
    }

    private func delete(_ item: TodoItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }

        let removed = items.remove(at: index)
        withAnimation(.easeInOut(duration: 0.2)) {
            pendingUndo = (removed, index)
        }
        persist()
        scheduleUndoDismiss()
    }

    private func undoDelete() {
        guard let pending = pendingUndo else { return }

        withAnimation(.easeOut(duration: 0.2)) {
            let index = min(pending.index, items.count)
            items.insert(pending.item, at: index)
            pendingUndo = nil
        }
        undoWork?.cancel()
        persist()
    }

    private func scheduleUndoDismiss() {
        undoWork?.cancel()
        let work = DispatchWorkItem {
            withAnimation(.easeIn(duration: 0.2)) {
                pendingUndo = nil
            }
        }
        undoWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 4, execute: work)
    }

    private func persist() {
        _ = SharedFiles.save(items: items)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func reload() {
        items = SharedFiles.load()?.items ?? []
    }

    // MARK: - 小工具

    private var dateString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 EEEE"
        return formatter.string(from: Date())
    }

    private func short(_ text: String) -> String {
        text.count > 12 ? String(text.prefix(12)) + "…" : text
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
