import SwiftUI
import UIKit

@main
struct LightDoApp: App {

    init() {
        // 让 List 的背景透明，由我们自己铺底色
        UITableView.appearance().backgroundColor = .clear
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
