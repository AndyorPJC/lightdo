import SwiftUI

/// 每天变化的内容：小组件底色 + 每日提示。
///
/// 用「当天起始时间 / 86400」得到稳定的日序号，
/// 同一个自然日内多次刷新不会跳变，第二天自动换一档。
enum DailyContent {

    // MARK: - 每日提示

    static let tips: [String] = [
        "先做最难的那一件，剩下的会轻很多",
        "把任务拆小，小到两分钟就能开始",
        "今天只需要三件重要的事",
        "想到就记下来，别让它在脑子里占位置",
        "完成一件就划掉一件，给自己一点正反馈",
        "留一点空白，别把一天排满",
        "动手比想清楚更重要，先开始再优化"
    ]

    static func tip(_ date: Date = Date()) -> String {
        tips[dayNumber(date) % tips.count]
    }

    // MARK: - 小组件每日底色

    /// 低饱和的纯色调，配深色文字，避免白底单调又不抢眼。
    private static let palette: [Color] = [
        Color(red: 0.863, green: 0.902, blue: 0.949),   // 雾蓝  #DCE6F2
        Color(red: 0.890, green: 0.922, blue: 0.875),   // 鼠尾草 #E3EBDF
        Color(red: 0.945, green: 0.890, blue: 0.851),   // 陶土  #F1E3D9
        Color(red: 0.914, green: 0.890, blue: 0.949),   // 丁香  #E9E3F2
        Color(red: 0.953, green: 0.918, blue: 0.839),   // 沙    #F3EAD6
        Color(red: 0.863, green: 0.929, blue: 0.914),   // 薄荷  #DCEDE9
        Color(red: 0.949, green: 0.875, blue: 0.894)    // 玫瑰  #F2DFE4
    ]

    static func widgetBackground(_ date: Date = Date()) -> Color {
        palette[dayNumber(date) % palette.count]
    }

    // MARK: - 日序号

    static func dayNumber(_ date: Date = Date()) -> Int {
        let calendar = Calendar(identifier: .gregorian)
        let start = calendar.startOfDay(for: date)
        return Int(start.timeIntervalSince1970 / 86_400)
    }
}
