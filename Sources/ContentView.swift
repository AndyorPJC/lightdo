import SwiftUI
import WidgetKit

struct ContentView: View {

    @State private var count = SharedStore.count
    @State private var appGroupOK = SharedStore.isAppGroupAvailable
    @State private var lastSaveOK = true
    @State private var fileStamp = "--:--:--"
    @State private var pingStamp = "未收到"

    var body: some View {
        NavigationView {
            VStack(spacing: 22) {

                Text("\(count)")
                    .font(.system(size: 88, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.blue)
                    .animation(.easeOut(duration: 0.15), value: count)

                HStack(spacing: 28) {
                    circleButton("minus.circle.fill", label: "减一") { update(count - 1) }
                    circleButton("plus.circle.fill", label: "加一") { update(count + 1) }
                }

                Button {
                    save(count)
                } label: {
                    Label("写入并刷新小组件", systemImage: "arrow.triangle.2.circlepath")
                        .font(.footnote.weight(.medium))
                }

                // ---- 自检面板 ----
                VStack(alignment: .leading, spacing: 7) {
                    Text("自检 · v3")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.secondary)

                    statusRow(ok: appGroupOK, okText: "App Group 容器可用", failText: "App Group 容器不可用")
                    statusRow(ok: lastSaveOK, okText: "共享文件写入成功", failText: "共享文件写入失败")

                    HStack(spacing: 7) {
                        Circle()
                            .fill(pingStamp == "未收到" ? Color.orange : Color.green)
                            .frame(width: 8, height: 8)
                        Text("小组件心跳：\(pingStamp)")
                            .font(.footnote.weight(.medium))
                            .foregroundColor(pingStamp == "未收到" ? .orange : .green)
                    }

                    Text("数据文件时间：\(fileStamp)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(UIColor.secondarySystemBackground))
                .cornerRadius(12)
                .padding(.horizontal, 20)

                Text("「小组件心跳」有值 = 小组件能写进同一个容器。\n若一直是「未收到」，说明小组件要么没跑起来，要么用的是别的容器。")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 26)

                Spacer()
            }
            .padding(.top, 16)
            .navigationTitle("链路自检")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear(perform: refresh)
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
                refresh()
            }
        }
        .navigationViewStyle(.stack)
    }

    private func circleButton(_ systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 50))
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
        WidgetCenter.shared.reloadAllTimelines()
        refresh()
    }

    private func refresh() {
        appGroupOK = SharedStore.isAppGroupAvailable

        if let snapshot = SharedStore.load() {
            count = snapshot.count
            fileStamp = timeString(snapshot.updatedAt)
        } else {
            count = 0
            fileStamp = "--:--:--"
            lastSaveOK = SharedStore.setCount(0)
        }

        if let at = SharedStore.lastWidgetPing() {
            pingStamp = timeString(at)
        } else {
            pingStamp = "未收到"
        }
    }

    private func timeString(_ ts: TimeInterval) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: Date(timeIntervalSince1970: ts))
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
