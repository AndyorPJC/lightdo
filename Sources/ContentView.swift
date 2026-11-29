import SwiftUI
import WidgetKit

struct ContentView: View {

    @State private var count = SharedStore.count
    @State private var appGroupOK = SharedStore.isAppGroupAvailable

    var body: some View {
        NavigationView {
            VStack(spacing: 28) {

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

                // ---- 自检区域：这一步就是本次 demo 的全部意义 ----
                VStack(spacing: 10) {
                    statusRow(
                        ok: appGroupOK,
                        okText: "App Group 已生效",
                        failText: "App Group 未生效"
                    )
                    Text(appGroupOK
                         ? "SharedStore.appGroup = \(SharedStore.appGroup)"
                         : "容器创建失败，小组件将无法共享数据")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
                .padding(.top, 8)

                Text("点几下加减号，然后回到桌面看小组件是否同步。\n第一次装完请先打开一次本 App，再添加小组件。")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)

                Spacer()
            }
            .padding(.top, 24)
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
        SharedStore.count = value
        // 主动通知 WidgetKit 立即重建时间线，不等系统按预算刷新
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func refresh() {
        count = SharedStore.count
        appGroupOK = SharedStore.isAppGroupAvailable
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
