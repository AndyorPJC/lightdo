import WidgetKit
import SwiftUI

/// 注意：这里用 @main + WidgetBundle 的写法。
/// 对应的 Packaging/Widget-Info.plist 里【不要】写 NSExtensionPrincipalClass，
/// 否则扩展会指向一个不存在的类，小组件会静默消失（无报错、加不到桌面）。
@main
struct LightDoWidgetBundle: WidgetBundle {
    var body: some Widget {
        LightDoWidget()
    }
}
