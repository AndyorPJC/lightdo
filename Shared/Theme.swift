import SwiftUI
import UIKit

/// 配色取自微软 Todo 的浅色/深色主题：
/// 浅色 #FAF9F8 底 / #FFFFFF 面 / #EDEBE9 线
/// 深色 #1B1A19 底 / #252423 面 / #3B3A39 线
///
/// 全局只保留一个强调色，其余靠留白和字重建立层级。
enum Theme {

    static let accent = Color(red: 0.145, green: 0.392, blue: 0.812)   // #2564CF

    static let page = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.106, green: 0.102, blue: 0.098, alpha: 1)
            : UIColor(red: 0.980, green: 0.976, blue: 0.973, alpha: 1)
    })

    static let surface = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.145, green: 0.141, blue: 0.137, alpha: 1)
            : .white
    })

    static let line = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.231, green: 0.227, blue: 0.220, alpha: 1)
            : UIColor(red: 0.929, green: 0.922, blue: 0.914, alpha: 1)
    })

    /// 未勾选圆环的描边色
    static let ring = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.478, green: 0.471, blue: 0.463, alpha: 1)
            : UIColor(red: 0.784, green: 0.776, blue: 0.765, alpha: 1)
    })

    // MARK: - 小组件专用

    /// 小组件底色是每日变化的浅色，文字固定用这套深色，保证对比度。
    static let ink = Color(red: 0.122, green: 0.165, blue: 0.216)          // #1F2A37
    static let inkSecondary = Color(red: 0.357, green: 0.400, blue: 0.459) // #5B6675
    static let inkLine = Color(red: 0.165, green: 0.220, blue: 0.290, opacity: 0.12)
}
