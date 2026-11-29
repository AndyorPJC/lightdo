import SwiftUI
import WidgetKit

struct ContentView: View {

    @State private var count = SharedStore.count
    @State private var appGroupOK = SharedStore.isAppGroupAvailable
    @State private var lastSaveOK = true

    var body: some View {
        NavigationView {
            VStack(spacing: 26) {

                Text("\(count)")
                    .font(.system(size: 96, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.blue)
                    .animation(.easeOut(duration: 0.15), value: count)

                HStack(spacing: 28) {
                    circleButton("minus.circle.fill", label: "减一") {
                        update(count - 1)
                    }
                    circleButton("plus.circle.fill", label: "加一") {
                        update(count + 1)
                    }
                }

                // ---- 自检区域 ----
                VStack(spacing: 8) {
                    statusRow(
                        ok: appGroupOK,
                        okText: "App Group 已生效",
                        failText: "App Group 未生效"
                    )
                    statusRow(
                        ok: lastSaveOK,
                        okText: "共享文件写入正常",
                        failText: "共享文件写入失败"
                    )
                    if let url = SharedStore.fileURL {
                        Text(url.lastPathComponent)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.top, 4)

                // 手动触发一次小组件刷新，方便验证
                Button {
                    save(count)
                    WidgetCenter.shared.reloadAllTimelines()
                } label: {
                    Label("刷新小组件", systemImage: "arrow.triangle.2.circlepath")
                        .font(.footnote.weight(.medium))
                }
                .padding(.top, 2)

                Text("改动数字后回到桌面看小组件。\n若小组件显示「等待同步」，说明它读不到共享容器。")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)

                Spacer()
            }
            .padding(.top, 20)
            .navigationTitle("链路自检")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear(perform: refresh)
        }
        .navigationViewStyle(.stack)
    }

    private func circleButton(_ systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 52))
                .foregroundColor(.blue)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func statusRow(ok: Bool, okText: String, failText: String) -> some View {
        HStack(spacing: 7) {
            Circle()
                .fill(ok ? Color.green : Color.red)
                .frame(width: 8, height: 8)
            Text(ok ? okText : failText)
                .font(.footnote.weight(.medium))
                .foregroundColor(ok ? .green : .red)
        }
    }

    private func update(_ value: Int) {
        count = value
        save(value)
    }

    private func save(_ value: Int) {
        lastSaveOK = SharedStore.setCount(value)
        // 主动通知 WidgetKit 立即重建时间线，不等系统按预算刷新
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func refresh() {
        appGroupOK = SharedStore.isAppGroupAvailable

        if let snapshot = SharedStore.load() {
            count = snapshot.count
        } else {
            // 首次启动时先落一份文件，让小组件有东西可读
            count = 0
            lastSaveOK = SharedStore.setCount(0)
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
